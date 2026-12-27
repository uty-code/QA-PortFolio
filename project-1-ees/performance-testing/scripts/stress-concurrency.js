import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter } from 'k6/metrics';
import {
  assertAuthenticatedHtml,
  extractCsrfToken,
  loginWithCsrf,
  requireEnv,
} from '../lib/auth.js';

const BASE_URL = (__ENV.BASE_URL || 'http://localhost:8080').replace(/\/$/, '');
const USER_PASSWORD = requireEnv('EES_USER_PASSWORD');

const USER_POOL = ['1011', '1012', '1013', '1014', '1015'];
// DX서비스팀(emp_id 1016) 전용 평가 항목 ID (qa-seed.sql: 255~258)
const RACE_ELEMENTS = ['255', '256', '257', '258'];

const raceRedirectOk = new Counter('r06_race_redirect_ok');
const raceServerErr = new Counter('r06_race_server_error');

export const options = {
  noCookiesReset: true,
  summaryTrendStats: ['avg', 'min', 'med', 'max', 'p(90)', 'p(95)', 'p(99)'],
  scenarios: {
    // R-06: 초기 evaluations_51 행이 0건인 mapping_id=647에 10개 VU가 동시 최초 Insert
    r06_initial_insert_race: {
      executor: 'per-vu-iterations',
      exec: 'runInitialInsertRace',
      vus: 10,
      iterations: 1,
      maxDuration: '30s',
    },
    // 고부하 Read Spike 한계 곡선 계측
    read_spike_stress: {
      executor: 'ramping-vus',
      exec: 'runReadSpike',
      startTime: '5s',
      startVUs: 0,
      stages: [
        { duration: '10s', target: 10 },
        { duration: '15s', target: 40 },
        { duration: '15s', target: 60 },
        { duration: '10s', target: 0 },
      ],
      gracefulRampDown: '5s',
    },
  },
  thresholds: {
    'http_req_failed{scenario:read_spike_stress}': ['rate<0.05'],
  },
};

let raceLoggedIn = false;
let spikeLoggedIn = false;

export function runInitialInsertRace() {
  if (!raceLoggedIn) {
    loginWithCsrf(BASE_URL, '1016', USER_PASSWORD);
    raceLoggedIn = true;
  }

  const wizRes = http.get(`${BASE_URL}/eval/my-evaluation/wizard?mappingId=647`, {
    tags: { name: 'GET /eval/my-evaluation/wizard (race)' },
  });
  assertAuthenticatedHtml(wizRes, 'race-wizard');

  const csrfToken = extractCsrfToken(wizRes.body);
  check(wizRes, {
    'race-wizard: csrf extracted': () => Boolean(csrfToken),
  });
  if (!csrfToken) return;

  const payload = {
    _csrf: csrfToken,
    mappingId: '647',
  };
  for (const elId of RACE_ELEMENTS) {
    payload[`score_${elId}`] = String(80 + (__VU % 10));
    payload[`reason_${elId}`] = `r06-race-vu-${__VU}`;
    payload[`version_${elId}`] = '0';
  }

  const res = http.post(`${BASE_URL}/eval/my-evaluation/submit`, payload, {
    redirects: 0,
    tags: { name: 'POST /eval/my-evaluation/submit (r06-race)' },
  });
  const location = res.headers['Location'] || res.headers['location'] || '';

  check(res, {
    'r06-race: no HTTP 500': (r) => r.status !== 500,
    'r06-race: redirected to /eval/my-evaluation': (r) =>
      r.status === 302 && location.includes('/eval/my-evaluation'),
  });

  if (res.status >= 500) {
    raceServerErr.add(1);
  } else if (res.status === 302 && location.includes('/eval/my-evaluation')) {
    raceRedirectOk.add(1);
  }
}

export function runReadSpike() {
  const empId = USER_POOL[(__VU - 1) % USER_POOL.length];
  if (!spikeLoggedIn) {
    loginWithCsrf(BASE_URL, empId, USER_PASSWORD);
    spikeLoggedIn = true;
  }

  const dashRes = http.get(`${BASE_URL}/dashboard`, {
    tags: { name: 'GET /dashboard (spike)' },
  });
  assertAuthenticatedHtml(dashRes, 'spike-dashboard');

  const listRes = http.get(`${BASE_URL}/eval/my-evaluation`, {
    tags: { name: 'GET /eval/my-evaluation (spike)' },
  });
  assertAuthenticatedHtml(listRes, 'spike-list');

  sleep(0.2);
}

export function handleSummary(data) {
  const outPath = __ENV.SUMMARY_OUT || 'reports/stress-summary.json';
  return {
    [outPath]: JSON.stringify(data, null, 2),
  };
}
