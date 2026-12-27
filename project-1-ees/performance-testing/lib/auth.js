import http from 'k6/http';
import { check } from 'k6';

/**
 * 필수 환경변수를 반환하며, 미설정 시 즉시 예외를 발생시킵니다.
 * (비밀번호 하드코딩 및 거짓 통과 방지)
 */
export function requireEnv(name) {
  const value = __ENV[name];
  if (!value) {
    throw new Error(`필수 환경변수 ${name}이(가) 설정되지 않았습니다.`);
  }
  return value;
}

/**
 * Spring Security HTML 폼에서 CSRF 토큰(_csrf)을 추출합니다.
 * name/value 속성 순서를 모두 허용합니다.
 */
export function extractCsrfToken(html) {
  if (!html) return null;
  const nameFirst = html.match(/<input[^>]*name=["']_csrf["'][^>]*value=["']([^"']+)["']/i);
  if (nameFirst) return nameFirst[1];
  const valueFirst = html.match(/<input[^>]*value=["']([^"']+)["'][^>]*name=["']_csrf["']/i);
  if (valueFirst) return valueFirst[1];
  return null;
}

/**
 * 평가 위저드 HTML에서 특정 평가 요소의 현재 version 값을 추출합니다.
 */
export function extractFieldValue(html, fieldName, fallback = '0') {
  if (!html) return fallback;
  const escaped = fieldName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const re1 = new RegExp(`<input[^>]*name=["']${escaped}["'][^>]*value=["']([^"']*)["']`, 'i');
  const m1 = html.match(re1);
  if (m1 && m1[1] !== '') return m1[1];
  const re2 = new RegExp(`<input[^>]*value=["']([^"']*)["'][^>]*name=["']${escaped}["']`, 'i');
  const m2 = html.match(re2);
  if (m2 && m2[1] !== '') return m2[1];
  return fallback;
}

/**
 * Form Login + CSRF 토큰 기반 인증을 수행하고 False Positive를 원천 차단합니다.
 * - GET /login -> _csrf 파싱
 * - POST /login (redirects: 0) -> 302 && Location 존재 && !Location.includes('/login') 검증
 */
export function loginWithCsrf(baseUrl, username, password) {
  const loginPageRes = http.get(`${baseUrl}/login`, {
    tags: { name: 'GET /login' },
  });

  const csrfToken = extractCsrfToken(loginPageRes.body);
  const gotToken = check(loginPageRes, {
    'login page 200 & csrf token extracted': (r) => r.status === 200 && Boolean(csrfToken),
  });
  if (!gotToken) {
    throw new Error(`[AUTH] ${username} 로그인 페이지/CSRF 추출 실패 (status=${loginPageRes.status})`);
  }

  const loginRes = http.post(
    `${baseUrl}/login`,
    {
      _csrf: csrfToken,
      username: String(username),
      password: String(password),
    },
    {
      redirects: 0,
      tags: { name: 'POST /login' },
    }
  );

  const location = loginRes.headers['Location'] || loginRes.headers['location'] || '';
  const loginOk = check(loginRes, {
    'login redirects away from /login (302)': (r) =>
      r.status === 302 && Boolean(location) && !location.includes('/login'),
  });

  if (!loginOk) {
    throw new Error(
      `[AUTH] ${username} 로그인 실패 (status=${loginRes.status}, location=${location})`
    );
  }
  return true;
}

/**
 * 인증된 HTML 응답임을 본문까지 이중 단언합니다.
 * (세션 만료로 로그인 화면이 200 반환되거나 Whitelabel 오류 페이지가 오는 거짓 통과 차단)
 */
export function assertAuthenticatedHtml(res, label) {
  return check(res, {
    [`${label}: HTTP 200`]: (r) => r.status === 200,
    [`${label}: not redirected to /login`]: (r) =>
      !String(r.url || '').includes('/login') && !String(r.body || '').includes('name="password"'),
    [`${label}: no error page`]: (r) =>
      !String(r.body || '').includes('Whitelabel Error Page'),
  });
}
