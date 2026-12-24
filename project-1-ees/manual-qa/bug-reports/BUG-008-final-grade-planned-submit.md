# [BUG-008] [최종 등급] `GET /form`은 차단하나 `POST /eval/final-grade/submit` 직접 호출 시 비진행(`PLANNED`) 차수에 평가·최종 등급 DB 적재 허용

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-12`](https://siu4858.atlassian.net/jira/browse/SCRUM-12) |
| **연관 TC** | `EES-GRADE-003` |
| **Severity / Priority** | `Critical` · `Highest (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-24 / *(미완료)* |
| **발견 환경** | Windows 11 / API 직접 호출 (Python `urllib` + CSRF) / 로컬 서버(`http://localhost:8080`) / 사번 `1041` (`ROLE_EXECUTIVE`) · 테스트 차수 `periodId=31` (`PLANNED`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 테스트 전용 차수 `2029년 QA 테스트-수정1` (`periodId=31`, 상태 **`PLANNED`**)에 `DX전략팀(deptId=3)` 평가 요소·유형별 가중치(`STAFF: PERFORMANCE 60 / COMPETENCY 40`, `LEADER: MULTI_DIMENSIONAL 100`)·등급 비율(`10/20/40/20/10`) 및 평가자 매핑 18건 구성 완료
- 임원 계정 **`1041` (`ROLE_EXECUTIVE`)** 로그인 세션 및 유효한 `_csrf` 토큰 확보
- 대상 매핑: 일반 사원 `1011` (`전략1`)의 `EXECUTIVE` 매핑 `mappingId=751`

## 2. 재현 절차 (Steps to Reproduce)
1. *(대조군)* 임원(`1041`) 세션으로 `GET http://localhost:8080/eval/final-grade/form?mappingId=751`을 호출한다. → `302` 리다이렉트 및 **`"평가 시작 전입니다."`** 경고로 정상 차단됨을 확인한다.
2. 같은 `PLANNED` 상태에서 임원(`1041`) 세션으로 `POST http://localhost:8080/eval/final-grade/submit`에 `mappingId=751`, `score_260=90`, `score_261=90`, `_csrf`를 포함해 직접 전송한다.
3. 리다이렉트 후 알림 배너와 MSSQL `evaluations_51`, `final_grades_51` 적재 여부를 조회한다.

## 3. 기대 결과 (Expected Result)
- `GET /eval/final-grade/form`과 동일하게 `POST /eval/final-grade/submit`에서도 차수 상태(`IN_PROGRESS` 여부)를 검증하여, `PLANNED`(또는 `COMPLETED`/`CLOSED`) 차수 요청은 거부되고 `evaluations_51`·`final_grades_51`에 데이터가 저장되지 않아야 한다.

## 4. 실제 결과 (Actual Result)
- `POST /eval/final-grade/submit`이 차수 상태 차단 없이 통과하며 **`302 -> http://localhost:8080/eval/final-grade?periodId=31&tab=staff`**로 리다이렉트되고 **`"평가가 성공적으로 제출되었습니다."`** 성공 배너가 출력되었다.
- MSSQL 조회 결과 **`evaluations_51` 2건(`score=90, SUBMITTED, version=1`)** 및 **`final_grades_51` 1건(`emp_id=1011, total_score=90, final_grade_code='B', version=1`)**이 실제로 적재되었다.
- *(원복 메모: 검증 완료 후 `period_id=31` 전용 테스트 데이터 전량 삭제 및 `PLANNED` 상태 복구 완료, `period_id=25` 운영 데이터 무손상 확인)*

## 5. 1차 원인 추정 (Root Cause)
- **`FinalGradeController.java` (`getForm` L204-207 vs `submitForm` L361-433):**
  - `getForm()`에는 `"PLANNED".equals(period.statusCode())` 차단 로직이 존재한다.
  - 반면 **`submitForm()`에는 평가 차수 상태 검증(`IN_PROGRESS` 여부 확인)이 전혀 없어**, 화면 진입을 막아도 직접 POST 호출로 평가 점수·최종 등급·상대평가 연산을 강제 실행할 수 있다. (`CLOSED` 마감 차수 변조 위험도 동일하게 존재)

## 6. 권장 조치
- `FinalGradeController.submitForm()` (및 가능하면 `EvaluationSubmitFacadeServiceImpl.submitAndProcess()` 서비스 계층)에 `!"IN_PROGRESS".equals(period.statusCode())` 검증을 추가해 비진행 차수의 모든 제출·재산출 요청을 차단한다.
- 동일 패턴(`GET`만 차단하고 `POST`는 미차단)이 다른 평가 컨트롤러(`MyEvaluation`, `Performance`, `MultiDimensional`)에도 없는지 전수 점검한다.
