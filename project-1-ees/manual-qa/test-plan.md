# EES 사원 평가 시스템 — 테스트 계획서 (Test Plan)

| 항목 | 내용 |
| :--- | :--- |
| **대상 시스템** | EES (Employee Evaluation System) — https://github.com/uty-code/eval-project |
| **문서 버전** | v1.0 (정적 코드 분석 반영 실전판) |
| **검증 범위** | 정적 리뷰 · 수동 TC(28건) · 탐색적 테스트 · API(Postman/Newman) · DB 정합성(MSSQL `_51`) · E2E(Playwright) |

---

## 1. 테스트 목적
평상시보다 **평가 마감 시점에 제출이 집중되는 B2B 사원 평가 시스템**의 핵심 상태 전이, RBAC 권한 통제, 점수/등급 계산 정합성, 입력 검증, 동시 제출 경합 처리의 품질 리스크를 검증한다.

## 2. 실제 시스템 구조 요약 (정적 테스트 확인 사항)
- **실제 상태 머신 (4단계):** `PLANNED → IN_PROGRESS → COMPLETED → CLOSED` *(README에는 3단계로 요약되어 있으나 실제 코드 `EvaluationPeriodServiceImpl.java` 기준 4단계)*
  - `PLANNED → IN_PROGRESS` 전이 시 **4대 선행 조건** 필수 통과: ① 진행 중 차수 중복 없음 ② 가중치 합계 100% ③ 상대평가 등급 비율 합계 100% ④ 평가자 매핑 정합성(ERROR 0건)
- **역할 체계 (4종) 및 테스트 계정** *(비밀번호는 `eval-project/README.md` 참조)*
  - `ROLE_ADMIN`: 사번 `1000`
  - `ROLE_MANAGER` (부서장/팀장): 사번 `1001`
  - `ROLE_USER` (일반 사원): 사번 `1011` *(원본 README의 `1002`는 DB `RETIRED` 상태)*
  - `ROLE_EXECUTIVE` (임원): 사번 `1041`
- **보안 구조:** Spring Security Form Login + CSRF 활성화 + `@EnableMethodSecurity` (`@PreAuthorize`)
- **DB 테이블 명명 규칙:** `TableAccessGuardInterceptor`로 인해 모든 업무 테이블에 `_51` 접미사 강제

---

## 3. 정적 테스트(Static Testing) 사전 도출 리스크 6건

> 테스트 실행 전 `Controller` / `Service` / `ERD.sql` 정적 리뷰를 통해 식별한 핵심 결함 후보입니다.

| ID | 영역 | 사전 도출 리스크 / 결함 후보 | 근거 위치 | 우선순위 |
| :---: | :--- | :--- | :--- | :---: |
| **R-01** | **RBAC 권한** | 주석은 "ADMIN만 접근 가능"이나 실제 `@PreAuthorize`가 `ADMIN, MANAGER, EXECUTIVE`로 열려 있음. 팀장이 `/eval/periods/{id}/delete`, `/reset`, `/transition` 및 `/eval/evaluators/initialize` 등 파괴적 엔드포인트 호출 가능 위험 | `EvaluationPeriodController.java`, `EvaluatorMappingController.java` | **P0** |
| **R-02** | **상태 전이** | `resetPeriod()`에 상태 제한이 없어 이미 마감된 `CLOSED` 차수까지 `PLANNED`로 강제 초기화하며 평가 점수(`evaluations_51`)·최종 등급(`final_grades_51`)을 전부 삭제할 위험 | `EvaluationPeriodServiceImpl.java` (`resetPeriod`) | **P0** |
| **R-03** | **IDOR & 상태 누락** | `FinalGradeController`의 `/form`, `/submit`에서 로그인 임원이 해당 `mappingId`의 실제 평가자인지 검증 누락. `/submit`에 `PLANNED`/`CLOSED` 차수 차단 누락 | `FinalGradeController.java` (`getForm`, `submitForm`) | **P0** |
| **R-04** | **제출 판정 오동작** | `savedMap.entrySet().stream().filter(...).allMatch(...)`는 빈 스트림일 때 `true`를 반환하는 Java Stream 함정이 있어 미작성/일부 작성 상태에서도 `submitted = true` 오판 위험 | `FinalGradeController.java` (`getForm`) | **P0** |
| **R-05** | **입력 경계값** | `EvaluationServiceImpl`에서 `Integer.valueOf()`만 수행하고 음수(`-10`)·만점 초과(`999`) 범위 검증 부재. `/register`에 비밀번호 빈값·최소 길이 검증 부재 | `EvaluationServiceImpl.java`, `RegisterController.java` | **P1** |
| **R-06** | **동시성 & DB 정합성** | `evaluations_51`에 `(mapping_id, element_id)` UNIQUE 제약 부재로 최초 제출 Insert 경합 시 중복 행 적재 위험. LRM 동점자 다수 발생 시 등급 TO 초과 배분 경계 동작 확인 필요 | `ERD.sql`, `ScoreCalculationServiceImpl.java` | **P0** |

---

## 4. 테스트 범위 (In / Out of Scope)

### In Scope
- 인증 · 회원가입(`/register`) · 역할별 접근 제어(RBAC / IDOR)
- 평가 차수 생성/수정/4단계 상태 전이/초기화(`reset`)
- 평가서 작성 · 점수 입력 경계값 · 낙관적 락 동시 수정 충돌
- 최종 등급(`final-grade`) 제출 판정 · 부서원 다면평가 완료 검증 · LRM 상대평가 배분
- MSSQL `_51` 테이블 데이터 정합성 교차 검증 (`db-validation/mssql-integrity-checks.sql`)
- 핵심 회귀 E2E 자동화(Playwright/Python)

### Out of Scope
- 운영 서버 침투 테스트 및 DDoS 검증
- 외부 SSO / 메신저 연동(미구현 범위)

---

## 5. 테스트 환경 및 데이터 안전 수칙

- **실행 환경:** Java 21, Spring Boot (`http://localhost:8080`), MSSQL 2022, Chrome 최신(`1280×720`)
- **도구:** Jira Cloud (`QA Testing`), Postman / `npx newman`, DBeaver(또는 SSMS), ScreenToGif, Python 3.12 + Pytest + Playwright

> [!WARNING]
> **데이터 안전 수칙 (필수 준수)**  
> `eval-project`는 기본 실행 시 개발/테스트용 공용 DB에 연결될 수 있습니다.  
> **`/delete`, `/reset`, `/initialize` 등 파괴적 테스트 케이스는 기존 운영/공용 차수가 아닌, 반드시 테스트 전용으로 새로 만든 차수(예: `2099년 QA 테스트 차수`) 또는 로컬 Docker MSSQL 환경에서만 수행합니다.**

---

## 6. 진입 / 종료 기준 (Entry / Exit Criteria)
- **진입 기준 (Entry):** 로컬 서버(`http://localhost:8080`) 기동 성공, 4종 역할 계정(`1000`, `1001`, `1011`, `1041`) 로그인 정상, 테스트 전용 데이터 준비 완료
- **종료 기준 (Exit):**
  - P0/P1 포함 전체 28건 점검 완료 (`EES-PERIOD-004`는 공용 `period_id=25` `IN_PROGRESS` 환경 제약으로 `Blocked`, 단위 테스트 보완 기록)
  - 발견 결함 10건(`SCRUM-5 ~ SCRUM-14`) 전원 Jira 등록 및 증빙 확보 (`BUG-001 ~ 006` GIF/PNG/MP4, `BUG-007 ~ 010` Playwright/API/SQL 재현 로그, `BUG-001`/`BUG-007` 수정·재검증 `Done` 완료; *※ `EES-EVAL-005`는 500 방어되나 Java 내부 예외 문구 노출이 관찰된 Low UX 항목으로 CSV에 별도 기록*)
  - `mssql-integrity-checks.sql` 정합성 검증 결과 기록 완료
  - 핵심 회귀 E2E(Playwright) 실행 및 HTML 리포트 저장 (`13 passed · 0 xfailed · 0 failed`, `xfail` 2건 해제 후 전체 통과)
