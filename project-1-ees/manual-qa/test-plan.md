# EES 사원 평가 시스템 — 테스트 계획서 (Test Plan)

| 항목 | 내용 |
| :--- | :--- |
| **대상 시스템** | EES (Employee Evaluation System) — https://github.com/uty-code/eval-project |
| **문서 버전** | v0.1 (초안 템플릿) |
| **작성자** | *(이름 / 이메일)* |
| **검증 범위** | 수동 TC · 탐색적 테스트 · API(Postman/Newman) · DB 정합성(MSSQL) · E2E(Playwright) · 부하(k6) |

---

## 1. 테스트 목적
평상시보다 **평가 마감 시점에 제출이 집중되는 B2B 사원 평가 시스템**의 핵심 비즈니스 로직, 권한 통제, 상태 전이, 데이터 정합성 및 동시 제출 경합 처리의 품질 리스크를 사전에 검증한다.

## 2. 테스트 범위 (In / Out of Scope)

### In Scope
- 인증 및 RBAC 권한 통제 (`ROLE_ADMIN`, `ROLE_MANAGER`, `ROLE_EMPLOYEE`)
- 평가 차수 상태 전이 (`PLANNED → IN_PROGRESS → CLOSED`)
- 다면 평가 매핑 생성/조회/수정 및 잠금(Period Lock) 정책
- 평가서 작성 · 임시저장 · 최종 제출 (동시 수정 / 낙관적 락 충돌 포함)
- LRM(최대 잔여법) 기반 상대평가 등급 산정 및 최종 결과 조회
- 주요 API 예외/권한 응답 및 MSSQL 데이터 정합성
- k6 기반 마감 직전 동시 평가 제출 부하/경합 시나리오

### Out of Scope
- 운영(Production) 인프라 보안 침투 테스트 및 DDoS 검증
- 외부 SSO / 사내 메신저 연동(미구현 범위)

## 3. 테스트 환경
- **Backend:** Java 21 (OpenJDK 21.0.6), Spring Boot, MyBatis
- **Database:** MSSQL 2022 (로컬 Docker 또는 개발용 DB)
- **Browser:** Chrome 최신 (Desktop `1280×720` 기준)
- **도구:** Jira Cloud, Postman / `npx newman`, DBeaver(또는 SSMS), Python 3.12 + Pytest + Playwright, k6 v2.0.0

## 4. 리스크 기반 우선순위 (P0 ~ P2)

| 우선순위 | 모듈 / 기능 | 품질 리스크 | 적용 테스트 기법 |
| :--- | :--- | :--- | :--- |
| **P0** | 평가 차수 상태 전이 | 마감 차수 수정 허용, 비허용 역행 전이 | 상태 전이 테스트 |
| **P0** | RBAC 권한 통제 | 사원/팀장의 타인·관리자 리소스 접근 및 수정 | 결정 테이블 + API 권한 테스트 |
| **P0** | LRM 상대평가 등급 산정 | TO 합계 불일치, 반올림·동점자 오차 | 경계값 분석(BVA) + 동등 분할(EP) + SQL 검증 |
| **P0** | 마감 직전 동시 제출 | Lost Update, 중복 제출, 500 오류 노출 | 낙관적 락 재현 + k6 동시성 테스트 |
| **P1** | 다면 평가 매핑 | 자기 평가/중복 매핑/부서 계층 오류 | 결정 테이블 + SQL 정합성 검증 |
| **P1** | 평가서 작성/임시저장/제출 | 필수값 누락 제출, 점수 범위 우회 | EP / BVA + API Negative 테스트 |
| **P2** | 검색/필터/UI 안내 | 검색 누락, 정렬 오류, 오류 메시지 불친절 | 탐색적 테스트 |

## 5. 진입 / 종료 기준 (Entry / Exit Criteria)
- **진입 기준 (Entry):** 테스트 서버(`http://localhost:8080`) 기동 확인, 테스트 계정(`ADMIN`/`MANAGER`/`EMPLOYEE`) 로그인 성공, 테스트 데이터 시딩 완료
- **종료 기준 (Exit):**
  - P0/P1 테스트 케이스 실행률 100%
  - `Critical / P0` 미해결 결함 0건
  - 회귀 핵심 시나리오 Playwright 자동화 통과 및 리포트 저장
  - MSSQL 정합성 검증 쿼리 이상 건수 0건

## 6. 산출물 목록
- 전체 테스트 케이스: `manual-qa/test-cases/ees-test-cases.csv`
- 탐색적 테스트 차터: `manual-qa/exploratory/session-charters.md`
- 결함 리포트: `manual-qa/bug-reports/` (Jira 티켓 1:1 매핑)
- API 테스트: `api-testing/postman/`
- DB 검증 쿼리: `db-validation/mssql-integrity-checks.sql`
- E2E 자동화: `e2e-playwright/`
- 부하 테스트: `performance-k6/`
