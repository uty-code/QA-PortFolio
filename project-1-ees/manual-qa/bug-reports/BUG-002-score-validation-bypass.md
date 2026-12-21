# [BUG-002] [평가 입력] 클라이언트 `min/max` 우회 시 음수(`-10`) · 만점 초과(`999`) 점수 DB 저장 (서버 검증 누락)

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-6`](https://siu4858.atlassian.net/jira/browse/SCRUM-6) |
| **연관 TC** | `EES-EVAL-003` (EP 음수 `-10`), `EES-EVAL-004` (BVA 만점 초과 `999`) |
| **Severity / Priority** | `High` · `High (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-21 / *(미완료)* |
| **발견 환경** | Windows 11 / Chrome / `http://localhost:8080/eval/my-evaluation/wizard?mappingId=641` / 사번 `1001` (`ROLE_MANAGER`), 항목 `a` (`name="score_243"`, `0~100.00`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 사번 `1001` (`ROLE_MANAGER`) 로그인 후 `나의 자가평가` 진행 중 차수(`2026 하반기 정기 평가`, `mappingId=641`) 수정 화면 진입
- 대상 항목 `a` (`score_243`) 허용 범위: `0 ~ 100.00` (초기 점수 `80`)

## 2. 재현 절차 (Steps to Reproduce)
1. `http://localhost:8080/eval/my-evaluation/wizard?mappingId=641`에 접속한다.
2. 점수 칸에 `-10`을 입력하고 제출을 시도하여 HTML5 클라이언트 검증(`값은 0 이상이어야 합니다.`) 동작을 확인한다.
3. Chrome DevTools `Elements` 탭에서 `name="score_243"` 입력 요소의 `min="0"` 속성을 제거한다.
4. `-10`을 입력하고 `자가평가 최종 제출`을 클릭한 뒤, 목록에서 `수정`을 다시 눌러 저장 값을 확인한다.
5. 동일한 방식으로 `max="100.00"` 속성을 제거한 뒤 `999`를 입력해 제출하고, 재진입하여 저장 값을 확인한다.

## 3. 기대 결과 (Expected Result)
- 클라이언트 검증(`min`/`max`)을 우회하더라도 **서버 측에서 `0 <= score <= element.maxScore` 범위를 검증**하여 비정상 입력(`-10`, `999`)을 거부하고 안내 메시지를 반환해야 하며, DB에 비정상 점수가 저장되지 않아야 한다.
- UI 환산점수 계산 역시 음수 점수가 그대로 `-10.0`으로 노출되지 않아야 한다.

## 4. 실제 결과 (Actual Result)
- **음수 입력(`-10`):**
  - `min="0"` 제거 후 제출 시 `"자가평가가 성공적으로 제출되었습니다."` 성공 배너와 함께 `POST /eval/my-evaluation/submit` → **`302`**로 정상 통과된다.
  - 화면 재진입 시 DB에서 **`-10`**이 그대로 조회되며, 우측 **다면 환산점수도 `-10.0`으로 음수 표시**된다.
- **만점 초과 입력(`999`):**
  - `max="100.00"` 제거 후 제출 시 서버에서 차단 없이 통과된다.
  - 화면 재진입 시 UI 환산점수만 `100.0`으로 상한 제한(clamp)되나, **실제 입력/DB 저장 값은 원값 `999`로 유지**된다.

## 5. 증빙 자료 (고화질 GIF · MP4 · DB 저장 확인 스틸 2종)

### 재현 GIF (뒷부분 정지 구간 컷편집 · 1600w 최적화)
![재현 GIF](./bug-002-score-validation-bypass.gif)

### DB 저장 확인 스틸 — 음수(`-10`) 재진입 화면
![음수 -10 저장 확인](./bug-002-saved-negative.jpg)

### DB 저장 확인 스틸 — 만점 초과(`999`) 재진입 화면
![만점 초과 999 저장 확인](./bug-002-saved-overflow.jpg)

- **고화질 비디오 (MP4):** [`bug-002-score-validation-bypass.mp4`](./bug-002-score-validation-bypass.mp4) (`1920w` H.264 CRF 18 — Jira/Notion 첨부 권장)
- **재현 GIF:** [`bug-002-score-validation-bypass.gif`](./bug-002-score-validation-bypass.gif) (`1600w` 2-pass 최적화 팔레트)
- **DB 저장 확인 스틸:** [`bug-002-saved-negative.jpg`](./bug-002-saved-negative.jpg), [`bug-002-saved-overflow.jpg`](./bug-002-saved-overflow.jpg)

## 6. 1차 원인 추정 (Root Cause)
- **`EvaluationServiceImpl.java` (`upsertEvaluations`, L55-59):** 점수 파라미터를 `Integer.valueOf(scoreStr.trim())`로 파싱만 수행하고, `0 <= score <= element.maxScore` 범위 검증 로직이 누락되어 있음.
- **`MyEvaluationFacadeServiceImpl.java` (`submitEvaluation`):** 권한·잠금·가중치 합계만 검증하고 개별 항목 점수 범위 검증이 없음.
- **`eval/my-evaluation/wizard.html` (`calculateScores`, L354-358):** 클라이언트 환산점수 계산 함수가 상한(`if (score > max) score = max;`)만 처리하고 하한(`score < 0`) 클램핑이 누락되어 `-10.0`이 그대로 노출됨.

## 7. 권장 조치 및 수정 후 회귀 검증 (Re-test)
- **권장 조치:**
  1. `EvaluationServiceImpl.upsertEvaluations()`에서 각 `elementId`의 `maxScore`를 조회해 `score < 0 || score > maxScore` 시 예외(`IllegalArgumentException`) 발생 및 트랜잭션 롤백 처리 (컨트롤러에서 오류 메시지 안내)
  2. `wizard.html` `calculateScores()`에 하한 방어(`if (score < 0) score = 0;`) 추가
  3. (보조) `evaluations_51` 테이블에 점수 범위 CHECK 제약 검토
- **재검증 결과 (Re-test):** *(수정 후 `-10`, `999` 거부 및 DB 원값 보존 확인 예정)*
- **데이터 원복:** 테스트 완료 후 `mappingId=641` 점수는 초기 값(`80`)으로 원복 대상
