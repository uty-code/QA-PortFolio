import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter, Rate } from 'k6/metrics';
import {
  assertAuthenticatedHtml,
  extractCsrfToken,
  extractFieldValue,
  loginWithCsrf,
  requireEnv,
} from '../lib/auth.js';

const BASE_URL = (__ENV.BASE_URL || 'http://localhost:8080').replace(/\/$/, '');
const USER_PASSWORD = requireEnv('EES_USER_PASSWORD');

// 일반 사원 5명(1011~1015) <-> SELF 매핑(642~646) 1:1 매핑
const USER_POOL = [
  { username: '1011', mappingId: '642' },
  { username: '1012', mappingId: '643' },
  { username: '1013', mappingId: '644' },
  { username: '1014', mappingId: '645' },
  { username: '1015', mappingId: '646' },
];

const ELEMENTS = ['245', '246', '247', '248'];

// 쓰기 결과 분리 계측 (다중 VU 동일 계정 공유 시 낙관적 락 충돌과 500 오류를 구분)
const submitSuccessRate = new Rate('submit_success_rate');
const optimisticLockConflicts = new Counter('optimistic_lock_conflict_count');
const submitServerErrors = new Counter('submit_server_error_count');

export const options = {
  noCookiesReset: true,
  summaryTrendStats: ['avg', 'min', 'med', 'max', 'p(90)', 'p(95)', 'p(99)'],
  scenarios: {
    deadline_peak: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '10s', target: 10 },
        { duration: '15s', target: 25 },
        { duration: '15s', target: 25 },
        { duration: '10s', target: 0 },
      ],
      gracefulRampDown: '5s',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<1000'],
    checks: ['rate>0.99'],
  },
};

let isLoggedIn = false;

export default function () {
  const user = USER_POOL[(__VU - 1) % USER_POOL.length];

  if (!isLoggedIn) {
    loginWithCsrf(BASE_URL, user.username, USER_PASSWORD);
    isLoggedIn = true;
  }

  // 평가 마감 피크 트래픽 모델: Read 70% / Write 30%
  const roll = Math.random();
  if (roll < 0.7) {
    const dashRes = http.get(`${BASE_URL}/dashboard`, {
      tags: { name: 'GET /dashboard' },
    });
    assertAuthenticatedHtml(dashRes, 'read-dashboard');

    const listRes = http.get(`${BASE_URL}/eval/my-evaluation`, {
      tags: { name: 'GET /eval/my-evaluation' },
    });
    assertAuthenticatedHtml(listRes, 'read-list');

    const wizRes = http.get(`${BASE_URL}/eval/my-evaluation/wizard?mappingId=${user.mappingId}`, {
      tags: { name: 'GET /eval/my-evaluation/wizard' },
    });
    assertAuthenticatedHtml(wizRes, 'read-wizard');
  } else {
    const wizRes = http.get(`${BASE_URL}/eval/my-evaluation/wizard?mappingId=${user.mappingId}`, {
      tags: { name: 'GET /eval/my-evaluation/wizard' },
    });
    assertAuthenticatedHtml(wizRes, 'write-wizard');

    const csrfToken = extractCsrfToken(wizRes.body);
    const hasCsrf = check(wizRes, {
      'write-wizard: csrf extracted': () => Boolean(csrfToken),
    });

    if (hasCsrf) {
      const formPayload = {
        _csrf: csrfToken,
        mappingId: user.mappingId,
      };
      const score = String(70 + (__ITER % 31));
      for (const elId of ELEMENTS) {
        formPayload[`score_${elId}`] = score;
        formPayload[`reason_${elId}`] = `k6 load vu=${__VU} iter=${__ITER}`;
        formPayload[`version_${elId}`] = extractFieldValue(wizRes.body, `version_${elId}`, '0');
      }

      const submitRes = http.post(`${BASE_URL}/eval/my-evaluation/submit`, formPayload, {
        redirects: 0,
        tags: { name: 'POST /eval/my-evaluation/submit' },
      });

      const location = submitRes.headers['Location'] || submitRes.headers['location'] || '';
      check(submitRes, {
        'submit: no HTTP 500': (r) => r.status !== 500,
        'submit: redirects to /eval/my-evaluation': (r) =>
          r.status === 302 && location.includes('/eval/my-evaluation'),
      });

      if (submitRes.status >= 500) {
        submitServerErrors.add(1);
        submitSuccessRate.add(false);
      } else if (submitRes.status === 302 && location.includes('/eval/my-evaluation')) {
        const afterRes = http.get(`${BASE_URL}/eval/my-evaluation`, {
          tags: { name: 'GET /eval/my-evaluation (post-submit)' },
        });
        assertAuthenticatedHtml(afterRes, 'post-submit-list');
        const body = String(afterRes.body || '');
        if (body.includes('alert-danger')) {
          if (body.includes('변경') || body.includes('충돌') || body.includes('버전') || body.includes('잠금')) {
            optimisticLockConflicts.add(1);
          }
          submitSuccessRate.add(false);
        } else {
          submitSuccessRate.add(true);
        }
      } else {
        submitSuccessRate.add(false);
      }
    }
  }

  sleep(0.3);
}

export function handleSummary(data) {
  const outPath = __ENV.SUMMARY_OUT || 'reports/load-summary.json';
  return {
    [outPath]: JSON.stringify(data, null, 2),
  };
}
