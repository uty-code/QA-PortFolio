# QA Engineer Portfolio (Source Artifacts & Automation)

> **Notion 메인 포트폴리오:** [QA 포트폴리오 (Notion)](https://app.notion.com/p/QA-436072048a6580d38cfed70bbf423dfb)  
> **GitHub Profile:** https://github.com/uty-code

백엔드·DB 구조를 이해하고, **리스크 기반 테스트 설계 → 결함 원인 분석 → API/DB 정합성 검증 → E2E 자동화(CI) → 비기능/AI 품질 검증**까지 연결하는 신입 QA 엔지니어 포트폴리오 원본 저장소입니다.

## 보유 자격증
- **ISTQB Foundation Level (CTFL)**
- **정보처리기사**

## 프로젝트 인덱스

| 프로젝트 | 대상 | 검증 영역 | 상태 |
| :--- | :--- | :--- | :--- |
| **[Project 1](./project-1-ees/)** | [EES 사원 평가 시스템](https://github.com/uty-code/eval-project) | 수동 TC 28건(ISTQB 4대 기법) · Jira 결함 10건 · Postman/Newman API · MSSQL 정합성 · Playwright E2E | 완료 (TC 28건 점검 · 결함 10건 · API 37 Assert · Playwright 13 E2E) |
| **[Project 2](./project-3-public-service/)** | 마이클(Mycle) iOS 상용 앱 (`iPhone 15`) | 블랙박스 TC 25건 · 모바일 인증 레이스 컨디션 · AI 챗봇 가드레일 우회 · BVA · GIF/영상 | 완료 (TC 25건 · 결함 4건) |
| **Project 3 (외부 레포)** | [IDEON (`sku-NLP-project/evaluation`)](https://github.com/sku-NLP-project/evaluation) | 3레포 팀 협업 AI 기획 챗봇 품질 평가 · `dev`/`eval`/`holdout` 분리 · PR별 A/B 회귀 검증 | 완료 (Holdout F1 `53.3% → 86.7%`, 오탐 `-60%`) |
| *(보류)* [project-2-aims-graph](./project-2-aims-graph/) | [AIMS-Graph (Second-Brain)](https://github.com/uty-code/Second-Brain) | JWT 보안 · Outbox→Kafka→Neo4j 비동기 일관성 · LLM Eval | 뼈대 생성 (미진행) |

## 기술 스택

| 영역 | 도구 · 기술 |
| :--- | :--- |
| **테스트 설계 · 관리** | ISTQB FL 기법 (EP / BVA / 결정 테이블 / 상태 전이), SBTM 탐색적 테스트, Jira Cloud, CSV/Markdown |
| **E2E 자동화 · 리포팅** | Python 3.12, Pytest, Playwright (POM), `pytest-html`, GitHub Actions |
| **API · DB · 성능** | Postman, Newman (`npx newman`), Chrome DevTools, MSSQL (SQL), k6 |
| **공통 기준 문서** | [QA 기준 및 기법 가이드 (`docs/qa-standards.md`)](./docs/qa-standards.md) |

## 디렉터리 구조

```text
c:\qa/
├── README.md
├── .gitignore
├── .github/workflows/
│   └── e2e-playwright.yml          # Playwright E2E CI 워크플로우
├── docs/
│   └── qa-standards.md             # Severity/Priority 기준 & ISTQB 기법 가이드
├── project-1-ees/                  # 메인: EES 풀사이클 QA
│   ├── manual-qa/
│   │   ├── test-plan.md
│   │   ├── test-cases/ees-test-cases.csv
│   │   ├── exploratory/session-charters.md
│   │   └── bug-reports/BUG-TEMPLATE.md
│   ├── api-testing/
│   │   ├── README.md
│   │   └── postman/
│   ├── db-validation/
│   │   └── mssql-integrity-checks.sql
│   ├── performance-k6/
│   │   └── README.md
│   └── e2e-playwright/             # Python + Pytest + Playwright (POM)
│       ├── requirements.txt
│       ├── pytest.ini
│       ├── conftest.py
│       ├── fixtures/
│       ├── pages/base_page.py
│       └── tests/test_env_smoke.py
├── project-2-aims-graph/           # 차별화: 비동기·AI QA 케이스 스터디
│   └── README.md
└── project-3-public-service/       # 보완: 상용 서비스 블랙박스 QA 분석
    └── README.md
```

## Playwright E2E 로컬 실행 방법 (Windows PowerShell)

```powershell
cd project-1-ees\e2e-playwright

# 가상환경 생성 및 패키지 설치 (최초 1회)
python -m venv .venv
.\.venv\Scripts\pip.exe install -r requirements.txt
.\.venv\Scripts\playwright.exe install chromium

# 환경 스모크 테스트 실행 (대상 서버 불필요)
.\.venv\Scripts\pytest.exe -m env

# 리포트 위치: project-1-ees\e2e-playwright\reports\report.html
```
