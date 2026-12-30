# QA Engineer Portfolio (Source Artifacts & Automation)

[![Playwright E2E CI (Python)](https://github.com/uty-code/QA-PortFolio/actions/workflows/e2e-playwright.yml/badge.svg)](https://github.com/uty-code/QA-PortFolio/actions/workflows/e2e-playwright.yml)

> **Notion 메인 포트폴리오:** [QA 포트폴리오 (Notion)](https://overjoyed-manager-d6d.notion.site/QA-436072048a6580d38cfed70bbf423dfb)  
> **GitHub Profile:** https://github.com/uty-code

백엔드·DB 구조를 이해하고, **리스크 기반 테스트 설계 → 결함 원인 분석 → API/DB 정합성 검증 → E2E 자동화 → AI/LLM 품질 검증**까지 연결하는 신입 QA 엔지니어 포트폴리오 원본 저장소입니다.

> **Jira 링크 안내:** 결함 리포트 내 `SCRUM-5 ~ SCRUM-14` 링크는 개인 Jira 프로젝트(`QA Testing`)이므로 비로그인 시 접근이 제한될 수 있습니다. 모든 결함 상세·재현 GIF/PNG/MP4 증빙은 각 프로젝트의 `bug-reports/` 폴더에서 바로 확인할 수 있습니다.

## 보유 자격증
- **ISTQB Foundation Level (CTFL)**
- **정보처리기사**

## 프로젝트 인덱스

| 프로젝트 | 대상 | 검증 영역 | 상태 |
| :--- | :--- | :--- | :--- |
| **[Project 1](./project-1-ees/)** | [EES 사원 평가 시스템](https://github.com/uty-code/eval-project) | 수동 TC 28건(ISTQB 4대 기법) · Jira 결함 10건(Done 2 · Open 8) · Postman/Newman API · MSSQL 정합성 · Playwright E2E · **`k6` 성능/동시성** · **4단계 CI Quality Gate** | 완료 (API 37 Assert · Playwright `13 passed` · `k6 p95 -24.3%` · `R-06` 중복 INSERT `40행` 실증) |
| **[Project 2](./project-2-mycle/)** | 마이클(Mycle) iOS 상용 앱 (`iPhone 15`) | 명세 기반 블랙박스 TC 25건 · 탐색적 테스트(모바일 인증 레이스 컨디션 · AI 챗봇 가드레일 우회 · 퍼널 이탈) · BVA · GIF/영상 | 완료 (TC 25건 · 결함 4건) |
| **[Project 3](./project-3-ideon/)** | [IDEON (`sku-NLP-project/evaluation`)](https://github.com/sku-NLP-project/evaluation) | 3레포 팀 협업 AI 기획 챗봇 품질 평가 · `dev`/`eval`/`holdout` 분리 · PR별 A/B 회귀 검증 | 완료 (Holdout F1 `53.3% → 86.7%`, 오탐 `-60%`) |

## 기술 스택

| 영역 | 도구 · 기술 |
| :--- | :--- |
| **테스트 설계 · 관리** | ISTQB FL 기법 (EP / BVA / 결정 테이블 / 상태 전이), SBTM 탐색적 테스트, Jira Cloud, CSV/Markdown |
| **E2E 자동화 · 리포팅** | Python 3.12, Pytest, Playwright (POM), `pytest-html`, GitHub Actions |
| **API · DB 검증** | Postman, Newman (`npx newman`), Chrome DevTools, MSSQL (SQL) |
| **성능 · CI/CD 검증** | `k6` v2.0.0, Docker MSSQL 2022, GitHub Actions (DB → API → E2E → k6 Quality Gate) |
| **공통 기준 문서** | [QA 기준 및 기법 가이드 (`docs/qa-standards.md`)](./docs/qa-standards.md) |

## 디렉터리 구조

```text
QA-PortFolio/
├── README.md
├── .gitignore
├── .github/workflows/
│   ├── e2e-playwright.yml          # Playwright 정적·수집·스모크 자동 검증 & 수동 스테이징 실행 워크플로우
│   └── ci-quality-gate.yml         # MSSQL 2022 + eval-project 기동 후 DB → API → E2E → k6 4단계 Quality Gate
├── docs/
│   └── qa-standards.md             # Severity/Priority 기준 & ISTQB 기법 가이드
├── project-1-ees/                  # Project 1: EES 풀사이클 QA
│   ├── README.md
│   ├── ci-seed/
│   │   └── qa-seed.sql             # 격리 MSSQL(EES_LOCAL) 결정적 시드 SQL
│   ├── manual-qa/
│   │   ├── test-plan.md
│   │   ├── test-cases/ees-test-cases.csv
│   │   ├── exploratory/session-charters.md
│   │   └── bug-reports/            # BUG-001 ~ BUG-010, BUG-TEMPLATE.md 및 GIF/MP4/PNG 증빙
│   ├── api-testing/
│   │   ├── README.md
│   │   └── postman/                # ees-api-collection.json, ees-local.environment.example.json
│   ├── db-validation/
│   │   ├── mssql-integrity-checks.sql
│   │   └── validation-report.md
│   ├── performance-testing/        # k6 성능·부하·동시성 검증 스위트 & 실측 리포트
│   │   ├── README.md
│   │   ├── performance-report.md
│   │   ├── lib/auth.js
│   │   └── scripts/                # smoke.js, load-deadline.js, stress-concurrency.js
│   └── e2e-playwright/             # Python + Pytest + Playwright (POM)
│       ├── .env.example
│       ├── README.md
│       ├── requirements.txt
│       ├── pytest.ini
│       ├── conftest.py
│       ├── pages/                  # base_page, login_page, register_page, evaluation_page
│       └── tests/                  # test_env_smoke, test_auth, test_register, test_evaluation, test_rbac_regression
├── project-2-mycle/                # Project 2: 상용 iOS 앱 블랙박스 & AI 챗봇 QA
│   ├── README.md
│   ├── test-cases/mycle-test-cases.csv
│   └── bug-reports/                # MYCLE-BUG-001 ~ 004 및 재현 GIF 3종
└── project-3-ideon/                # Project 3: 팀 협업 AI 기획 챗봇 품질 평가 요약
    └── README.md
```

## Playwright E2E 로컬 실행 방법 (Windows PowerShell)

```powershell
cd project-1-ees/e2e-playwright

# 가상환경 생성 및 패키지 설치 (최초 1회)
python -m venv .venv
.\.venv\Scripts\pip.exe install -r requirements.txt
.\.venv\Scripts\playwright.exe install chromium

# 환경 스모크 테스트 실행 (대상 서버 불필요)
.\.venv\Scripts\pytest.exe -m env

# 리포트 위치: project-1-ees/e2e-playwright/reports/report.html
```
