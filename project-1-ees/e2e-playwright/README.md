# EES E2E Test Automation (Python + Pytest + Playwright)

`eval-project`의 핵심 사용자 플로우와 회귀 리스크를 **Python 3.12 + Pytest + Playwright (POM 패턴)**으로 자동 검증합니다.

## 디렉터리 및 파일 구성

```text
e2e-playwright/
├── .env.example                 # 환경변수 예시 (민감 정보 미포함)
├── conftest.py                  # Pytest 공통 Fixture 및 reports 디렉터리 생성
├── pytest.ini                   # 마커 및 pytest-html 리포트 설정
├── requirements.txt             # Python 의존성
├── pages/                       # Page Object Model (화면 조작 계층)
│   ├── base_page.py             # 공통 goto / expect_visible 유틸리티
│   ├── login_page.py            # /login 로그인 화면
│   ├── register_page.py         # /register 사원 등록 신청 화면
│   └── evaluation_page.py       # /eval/my-evaluation 자가평가 마법사 화면
└── tests/                       # 테스트 검증 계층
    ├── test_env_smoke.py        # [env] 대상 서버 불필요 환경 스모크 (1건)
    ├── test_auth.py             # [smoke] 4종 역할 로그인 및 오답 비밀번호 (5건)
    ├── test_register.py         # [regression] HTML5 우회 서버 정규식 검증 (2건)
    ├── test_evaluation.py       # [regression] 정상(80)·경계값(0/100) 제출 및 원복 (3건)
    └── test_rbac_regression.py  # [rbac] 임원 접근 차단 및 SCRUM-5 회귀 가드 (2건)
```

## 테스트 스위트 상세

| 테스트 파일 | 마커 | 연관 TC / 결함 | 건수 | 핵심 검증 포인트 |
| :--- | :--- | :--- | :---: | :--- |
| `tests/test_env_smoke.py` | `env` | 환경 확인 | 1 | 외부 서버 없이 Playwright + Chromium 구동 검증 |
| `tests/test_auth.py` | `smoke` | `EES-AUTH-001` (`SCRUM-11 / BUG-007`), `EES-AUTH-002` | 5 | `@pytest.mark.parametrize`로 `ADMIN`/`EXECUTIVE`/`MANAGER`/`USER` 4종 로그인 + 오답 비밀번호 오류 안내 (`SCRUM-11` 수정·재검증 후 `xfail` 해제·회귀 승격) |
| `tests/test_register.py` | `regression` | `EES-AUTH-003` | 2 | `form.noValidate = true`로 HTML5 기본 검증을 우회해 백엔드 정규식 차단 검증 (DB 오염 0건) |
| `tests/test_evaluation.py` | `regression` | `EES-EVAL-001`, `EES-EVAL-002` | 3 | 정상(`80`) · 경계값(`0`/`100`) 제출 및 재진입 DB 반영 확인 후 `try/finally`로 원래 점수 자동 원복 |
| `tests/test_rbac_regression.py` | `rbac` | `EES-RBAC-005`, `EES-RBAC-002` (`SCRUM-5`) | 2 | 임원 자가평가 접근 차단 검증 + 팀장 `/eval/periods` 접근 차단 정식 회귀 테스트 (`SCRUM-5` 수정·재검증 후 `xfail` 해제) |

## 로컬 실행 방법 (Windows PowerShell)

```powershell
cd project-1-ees/e2e-playwright

# 최초 1회: 가상환경 생성 및 패키지·브라우저 설치
python -m venv .venv
.\.venv\Scripts\pip.exe install -r requirements.txt
.\.venv\Scripts\playwright.exe install chromium

# 환경변수 파일 준비 (.env는 gitignored)
Copy-Item .env.example .env
# .env 파일을 열어 EES_ADMIN_PASSWORD, EES_USER_PASSWORD 실제 값 입력

# 전체 E2E 스위트 실행 (EES 서버 http://localhost:8080 기동 필요)
.\.venv\Scripts\pytest.exe --tracing=retain-on-failure

# HTML 리포트 열기
Start-Process .\reports\report.html
```

## 최종 실행 결과 요약 (2026-12-24)

- **총 13개 테스트 (실제 EES E2E 12건 + 대상 서버 불필요 환경 스모크 1건):** **`13 passed` / `0 xfailed` / `0 failed`** *(2026-12-24 `eval-project@384087b` 수정 반영 후 재검증 통과)*
  - `SCRUM-11 / BUG-007` (`test_login_all_roles_success[USER-1011]`): 수정 전 `xfail` → `dashboard_emp.html` `periodName` 수정 후 **`PASSED` (정식 회귀 승격)**
  - `SCRUM-5 / BUG-001` (`test_manager_blocked_from_eval_periods_regression`): 수정 전 `xfail` → `EvaluationPeriodController` `@PreAuthorize("hasRole('ADMIN')")` 수정 후 **`PASSED` (정식 회귀 승격)**
  - `pytest.ini`에 `xfail_strict = true`를 적용해 추후 결함을 `xfail`로 추적할 때 수정 후 `XPASS`가 조용히 통과하지 않고 테스트 정리를 강제합니다. 또한 `.env` 미설정 시 `RuntimeError`로 즉시 실패해 환경 누락이 `XFAIL`로 숨겨지지 않습니다.
- **리포트 경로:** `reports/report.html` (`--self-contained-html`, gitignored)
- **Trace 경로:** `test-results/` (`--tracing=retain-on-failure`, 실패 시 자동 저장)

## 주요 QA 성과

1. **자동화로 실전 P0 결함(`SCRUM-11 / BUG-007`) 조기 발견:** 4종 역할 `@pytest.mark.parametrize` 로그인 자동화를 실행하던 중, 과거 평가 이력이 있는 일반 사원(`1011`)의 `/dashboard` 진입 시 `dashboard_emp.html(L194)`의 `history.period_name` 오타(`MyRecentGradeDTO.periodName` 불일치)로 인한 HTTP 500 크래시·검정 화면을 자동으로 검출하고 `xfail` 회귀 테스트로 등록했습니다.
2. **결함 생명주기 완결 (`Fail → xfail → Fix → Re-test → Pass`):** 미수정 결함(`SCRUM-5`, `SCRUM-11 / BUG-007`)을 `pytest.mark.xfail`로 관리하다가 `eval-project@384087b` 패치 후 `xfail`을 제거하고 **`13 passed / 0 xfailed / 0 failed`** 정식 회귀 테스트로 승격했습니다.
3. **테스트 멱등성 및 DB 원복 보장:** 실제 DB 값을 수정하는 `EES-EVAL-001/002` 테스트는 기존 점수를 백업한 뒤 `try/finally` 블록에서 성공·실패와 무관하게 원래 점수로 자동 원복합니다.
