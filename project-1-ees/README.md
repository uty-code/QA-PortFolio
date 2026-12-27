# Project 1 — EES 사원 평가 시스템 풀사이클 QA & E2E 자동화

> **Notion 상세 페이지:** [[Project 1] EES 사원 평가 시스템 — 풀사이클 QA & E2E 자동화](https://overjoyed-manager-d6d.notion.site/Project-1-EES-QA-E2E-43d072048a65812094e7ccb3743cf249)  
> **대상 저장소:** https://github.com/uty-code/eval-project (Java 21 · Spring Boot · MyBatis · MSSQL)

백엔드·DB 구조를 이해한 상태에서 **정적 리뷰(`R-01 ~ R-06`) → 테스트 계획/수동 TC(28건) → 탐색적 테스트(SBTM) → API(Postman/Newman) → MSSQL 정합성 → Playwright(POM) E2E → `k6` 성능·동시성 → 4단계 CI Quality Gate**까지 수행한 메인 QA 프로젝트입니다.

> **Jira 링크 안내:** 본 프로젝트의 Jira 티켓(`SCRUM-5 ~ SCRUM-14`)은 개인 Atlassian Cloud 워크스페이스에 등록되어 있어 비로그인 시 열람이 제한될 수 있습니다. 모든 결함의 상세 내용·1차 원인 분석(RCA)·재현 GIF/PNG/MP4 증빙은 아래 `manual-qa/bug-reports/` 폴더에서 바로 확인할 수 있습니다.

---

## 산출물 구성

| 영역 | 경로 | 요약 |
| :--- | :--- | :--- |
| **테스트 계획서** | [`manual-qa/test-plan.md`](./manual-qa/test-plan.md) | 정적 코드 리뷰 기반 6대 리스크(`R-01 ~ R-06`), 검증 범위, 데이터 안전 수칙, 진입/종료 기준 |
| **테스트 케이스 (28건)** | [`manual-qa/test-cases/ees-test-cases.csv`](./manual-qa/test-cases/ees-test-cases.csv) | `UTF-8 BOM` CSV · **`Pass 17` / `Fail 10` / `Blocked 1` / `Not Run 0`** *(수정·재검증 Pass 2건 포함)* |
| **탐색적 테스트 차터** | [`manual-qa/exploratory/session-charters.md`](./manual-qa/exploratory/session-charters.md) | SBTM 기반 세션 차터 및 관찰 기록 |
| **결함 리포트 (10건)** | [`manual-qa/bug-reports/`](./manual-qa/bug-reports/) | `BUG-001 ~ BUG-010` (`SCRUM-5 ~ SCRUM-14`: Critical 6 · High 3 · Medium 1 / **`Done 2 · Open 8`**) 및 재현 GIF/MP4/PNG |
| **API 테스트** | [`api-testing/`](./api-testing/) | Postman v2.1 / Newman CLI · 6개 폴더 · 25개 요청 · 37 Assertions (100% Pass) |
| **DB 정합성 검증** | [`db-validation/`](./db-validation/) | `mssql-integrity-checks.sql` (7종 점검 쿼리, `NULL` 방어 포함) · `validation-report.md` |
| **E2E 자동화** | [`e2e-playwright/`](./e2e-playwright/) | Python 3.12 + Pytest + Playwright(POM 3종) · 총 13건(E2E 12 + 환경 스모크 1, **`13 passed · 0 xfailed · 0 failed`**) |
| **격리 CI 시드** | [`ci-seed/qa-seed.sql`](./ci-seed/qa-seed.sql) | Docker MSSQL(`EES_LOCAL`) 전용 결정적 시드 SQL (`DX전략팀`/`DX서비스팀`/전사 공통 평가 요소·매핑·과거 이력) |
| **성능·동시성 (`k6`)** | [`performance-testing/`](./performance-testing/) | CSRF·세션 유지(`noCookiesReset`) 이중 단언 스위트 3종 · `Baseline vs Tuned` (**`p95 -24.3%`, `p99 -26.1%`**) · **`R-06` 중복 INSERT 실증(10 VU → `40행`)** |
| **풀스택 CI Quality Gate** | [`../.github/workflows/ci-quality-gate.yml`](../.github/workflows/ci-quality-gate.yml) | GitHub Actions에서 MSSQL 2022 + `eval-project` 자동 기동 → **DB → Newman → Playwright → k6 Smoke** 4단계 검증 및 리포트 아티팩트 업로드 |
