# EES Performance & Concurrency Testing (`k6`)

`eval-project`의 기존 성능 스크립트(`eval/benchmarks/k6-concurrency.js`)는 Spring Security CSRF 토큰(`_csrf`)을 전송하지 않고 리다이렉트(`302`) 여부만 확인해 **로그인 실패·CSRF 차단 응답이 정상으로 집계되는 False Positive 위험**이 존재했습니다.

본 스위트는 이를 보완해 **CSRF 자동 파싱 + `Location` 리다이렉트 검증 + 인증된 HTML 본문 이중 단언**을 적용하고, **격리된 Docker MSSQL(`EES_LOCAL`)** 환경에서만 실행하도록 설계한 QA 성능·부하·동시성 검증 스위트입니다.

## 파일 구성

| 경로 | 역할 | 핵심 검증 포인트 |
| :--- | :--- | :--- |
| `lib/auth.js` | 공통 인증·검증 헬퍼 | `_csrf` 파싱, `POST /login` `302` 및 `/login` 이탈 단언, HTML 본문 이중 단언, 필수 환경변수 검증 |
| `scripts/smoke.js` | CI Quality Gate용 스모크 (`3 VUs`, `15s`, `noCookiesReset: true`) | `http_req_failed == 0`, `checks == 100%`, `p(95) < 500ms` |
| `scripts/load-deadline.js` | 평가 마감 피크 부하 (`ramping-vus` 최대 `25 VUs`, `50s`, `noCookiesReset: true`) | Read 70% / Write 30%, 쓰기 성공률 vs 낙관적 락 충돌 건수 분리 계측 |
| `scripts/stress-concurrency.js` | `R-06` 최초 Insert 동시성 경합 + Read Spike (`60 VUs`, `noCookiesReset: true`) | `mapping_id=647` 초기 행 0건 상태에서 10 VU 동시 제출 후 DB 중복 행(`Query #5`) 교차 검증 |
| `performance-report.md` | 실측 결과 및 `Baseline vs Tuned` 분석 리포트 | 정량 비교 수치, `R-06` DB 실측 증빙, 개선 권고안 |

## 안전 수칙

> **중요:** 모든 부하·스트레스 테스트는 반드시 격리된 로컬 Docker MSSQL(`SPRING_PROFILES_ACTIVE=local`, `EES_LOCAL`)에서만 수행합니다. 공용 개발 DB(`SKUEDU`, `dev`) 대상 실행을 금지합니다.

## 로컬 실행 방법 (Windows PowerShell)

```powershell
# 1. 환경변수 주입 (.env 파일에서 세션으로만 로드, 출력/커밋 금지)
Get-Content .\project-1-ees\e2e-playwright\.env | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]+)=(.*)$') {
        Set-Item -Path "Env:$($matches[1].Trim())" -Value $matches[2].Trim()
    }
}

# 2. 리포트 디렉터리 생성
New-Item -ItemType Directory -Force -Path .\project-1-ees\performance-testing\reports | Out-Null

# 3. Smoke / Load / Stress 실행
k6 run .\project-1-ees\performance-testing\scripts\smoke.js
k6 run --env SUMMARY_OUT=project-1-ees/performance-testing/reports/load-baseline.json .\project-1-ees\performance-testing\scripts\load-deadline.js
k6 run --env SUMMARY_OUT=project-1-ees/performance-testing/reports/stress-summary.json .\project-1-ees\performance-testing\scripts\stress-concurrency.js
```
