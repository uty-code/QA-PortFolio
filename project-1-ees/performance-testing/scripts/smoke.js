import http from 'k6/http';
import { check, sleep } from 'k6';
import { assertAuthenticatedHtml, loginWithCsrf, requireEnv } from '../lib/auth.js';

const BASE_URL = (__ENV.BASE_URL || 'http://localhost:8080').replace(/\/$/, '');
const ADMIN_PASSWORD = requireEnv('EES_ADMIN_PASSWORD');
const USER_PASSWORD = requireEnv('EES_USER_PASSWORD');

const ACCOUNTS = [
  { username: '1000', password: ADMIN_PASSWORD, targetPath: '/eval/periods', label: 'periods' },
  { username: '1001', password: USER_PASSWORD, targetPath: '/eval/my-evaluation', label: 'manager-my-eval' },
  { username: '1011', password: USER_PASSWORD, targetPath: '/eval/my-evaluation', label: 'user-my-eval' },
  { username: '1041', password: USER_PASSWORD, targetPath: '/eval/final-grade', label: 'exec-final-grade' },
];

export const options = {
  noCookiesReset: true,
  summaryTrendStats: ['avg', 'min', 'med', 'max', 'p(90)', 'p(95)', 'p(99)'],
  vus: 3,
  duration: '15s',
  thresholds: {
    http_req_failed: ['rate==0'],
    checks: ['rate==1.0'],
    http_req_duration: ['p(95)<500'],
  },
};

let isLoggedIn = false;

export default function () {
  const account = ACCOUNTS[(__VU - 1) % ACCOUNTS.length];

  if (!isLoggedIn) {
    loginWithCsrf(BASE_URL, account.username, account.password);
    isLoggedIn = true;
  }

  const healthRes = http.get(`${BASE_URL}/internal-monitor/health`, {
    tags: { name: 'GET /internal-monitor/health' },
  });
  check(healthRes, {
    'health: status 200 & UP': (r) => r.status === 200 && String(r.body || '').includes('UP'),
  });

  const dashboardRes = http.get(`${BASE_URL}/dashboard`, {
    tags: { name: 'GET /dashboard' },
  });
  assertAuthenticatedHtml(dashboardRes, 'dashboard');

  const targetRes = http.get(`${BASE_URL}${account.targetPath}`, {
    tags: { name: `GET ${account.targetPath}` },
  });
  assertAuthenticatedHtml(targetRes, account.label);

  sleep(0.5);
}

export function handleSummary(data) {
  const outPath = __ENV.SUMMARY_OUT || 'reports/k6-smoke-summary.json';
  return {
    [outPath]: JSON.stringify(data, null, 2),
  };
}
