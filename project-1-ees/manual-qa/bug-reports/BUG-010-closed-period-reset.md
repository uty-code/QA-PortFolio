# [BUG-010] [평가 차수] 마감(`CLOSED`) 상태의 평가 차수에도 `/eval/periods/{id}/reset` 초기화 허용 및 전체 평가·등급 데이터 전량 삭제

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-14`](https://siu4858.atlassian.net/jira/browse/SCRUM-14) |
| **연관 TC** | `EES-PERIOD-006` |
| **Severity / Priority** | `Critical` · `Highest (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-24 / *(미완료)* |
| **발견 환경** | Windows 11 / API 직접 호출 (Python `urllib` + CSRF) + MSSQL 조회 / 로컬 서버(`http://localhost:8080`) / 사번 `1000` (`ROLE_ADMIN`) · 테스트 차수 `periodId=31` (`CLOSED`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 테스트 전용 차수 `2029년 QA 테스트-수정1` (`periodId=31`)에 평가 데이터(`evaluations_51` **8건**, `final_grades_51` **4건**)를 적재한 뒤, 해당 테스트 차수만 **`status_code = 'CLOSED'`**로 설정 *(기존 운영/마감 차수 `25, 24, 18, 14` 미변경)*
- 관리자 계정 **`1000` (`ROLE_ADMIN`)** 로그인 세션 및 유효한 `_csrf` 토큰 확보

## 2. 재현 절차 (Steps to Reproduce)
1. 관리자(`1000`) 세션으로 `CLOSED` 상태의 테스트 차수 `periodId=31` (`evaluations_51` 8건, `final_grades_51` 4건)에 `POST http://localhost:8080/eval/periods/31/reset` (`_csrf` 포함)을 호출한다.
2. 리다이렉트 화면 메시지와 MSSQL `evaluation_periods_51`, `evaluations_51`, `final_grades_51`의 변경 여부를 확인한다.

## 3. 기대 결과 (Expected Result)
- `CLOSED`(마감) 또는 `COMPLETED`(완료) 상태의 평가 차수는 감사·이력 보존을 위해 초기화가 엄격히 차단되어야 하며, 기존 상태(`CLOSED`)와 평가·등급 데이터(`8건 / 4건`)가 그대로 유지되어야 한다.

## 4. 실제 결과 (Actual Result)
- 차단 없이 `302 -> http://localhost:8080/eval/periods`로 정상 통과하며 **`"차수가 계획 단계로 초기화되었으며 모든 평가 데이터가 삭제되었습니다."`** 메시지가 출력되었다.
- MSSQL 조회 결과:
  - `evaluation_periods_51.status_code`: **`CLOSED` → `PLANNED`**로 강제 역행
  - `evaluations_51`: **`8건` → `0건`** 전량 삭제
  - `final_grades_51`: **`4건` → `0건`** 전량 삭제
- *(추가 위험: `SCRUM-5` / `BUG-001`의 `ROLE_MANAGER` 접근 허용 결함과 결합될 경우, 팀장 계정이 마감 완료된 과거 평가 차수의 전사 데이터를 초기화할 수 있는 치명적 복합 위험 존재)*
- *(원복 메모: `period_id=31` 전용 테스트 설정 데이터까지 모두 정리해 `PLANNED|0|0|0|0|0|0` 복구 완료, `period_id=25` 운영 데이터 `IN_PROGRESS|23|1010` 무손상 확인)*

## 5. 1차 원인 추정 (Root Cause)
- **`EvaluationPeriodServiceImpl.java` (`resetPeriod` L440-455):**
  - 코드 주석에 `"진행 중인 경우만 초기화 가능하도록 제한할 수 있으나, 일단 모든 상태에서 가능하게 함. 단, 이미 CLOSED된 경우 등은 막는 것이 안전할 수 있음."`이라고만 적혀 있고, **실제 상태 검증 로직이 전혀 구현되어 있지 않다.**
- **`EvaluationPeriodController.java` (`resetPeriod` L235-242):**
  - 상태 검증이나 관리자 전용 `@PreAuthorize("hasRole('ADMIN')")` 제한 없이 서비스 메서드를 그대로 호출한다.

## 6. 권장 조치
- `EvaluationPeriodServiceImpl.resetPeriod()`에 `"CLOSED".equals(period.getStatusCode()) || "COMPLETED".equals(period.getStatusCode())` 시 `IllegalStateException`을 발생시키는 차단 로직을 추가한다(필요 시 `IN_PROGRESS` 상태에서만 허용).
- `EvaluationPeriodController.resetPeriod()`에 `@PreAuthorize("hasRole('ADMIN')")`를 적용하고(`SCRUM-5` 조치 병행), 초기화 감사 로그를 기록한다.
