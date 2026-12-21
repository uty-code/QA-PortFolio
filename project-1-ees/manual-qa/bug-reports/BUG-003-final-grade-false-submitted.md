# [BUG-003] [최종 등급] 2차 평가 미제출 대상자가 폼 진입 시 "제출 완료"로 거짓 표시됨 (상태 불일치)

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-7`](https://siu4858.atlassian.net/jira/browse/SCRUM-7) |
| **연관 TC** | `EES-GRADE-001` |
| **Severity / Priority** | `High` · `High (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-21 / *(미완료)* |
| **발견 환경** | Windows 11 / Chrome / 로컬 서버(`http://localhost:8080`) / 사번 `1041` (`ROLE_EXECUTIVE`), 피평가자 `1016 서비스1` (`DX서비스팀`, `mappingId=685`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 임원 계정 사번 **`1041` (`ROLE_EXECUTIVE`)** 로그인 상태
- `2026 하반기 정기 평가` 일반사원 그룹 중 1차 평가만 완료되고 임원(2차) 평가가 아직 미제출인 대상자 존재 (`1016 서비스1`, `mappingId=685`)

## 2. 재현 절차 (Steps to Reproduce)
1. 임원 계정(`1041`)으로 로그인 후 `http://localhost:8080/eval/final-grade?tab=staff`에 접속한다.
2. 목록에서 `1016 서비스1` 행의 성과/역량 `2차평가`가 모두 `-`(미제출), 상태가 **`대기`**, 진행 버튼이 **`진행`**인 것을 확인한다.
3. 해당 행의 **`진행`** 버튼을 클릭해 `/eval/final-grade/form?mappingId=685&tab=staff`로 이동한다.
4. 화면 상단 상태 배너와 기본 입력 값을 확인한다.

## 3. 기대 결과 (Expected Result)
- 임원(2차) 평가가 아직 제출되지 않은 대상자이므로, 상세 폼 진입 시에도 **미제출 상태**로 표시되어야 하며 `"평가가 제출된 상태입니다."` 배너가 노출되지 않아야 한다.

## 4. 실제 결과 (Actual Result)
- 목록(`/eval/final-grade?tab=staff`)에서는 `1016 서비스1`의 `2차평가`가 **`-`**, 상태가 **`대기`**로 표시된다.
- 그러나 상세 폼(`/eval/final-grade/form?mappingId=685&tab=staff`)에 진입하면 2차 평가를 제출한 적이 없음에도 상단에 초록색 배너 **`"평가가 제출된 상태입니다. 내용을 수정하여 재제출할 수 있습니다."`**가 거짓 노출된다.
- **비즈니스 임팩트:** 임원이 해당 직원의 최종 등급이 이미 확정·제출된 것으로 오인하여 **실제 2차 평가를 누락(미확정)**할 수 있는 상태 불일치 결함이다.

## 5. 증빙 자료 (목록 대기 vs 폼 거짓 완료 대조 스틸 2종)

### 증빙 1 — 목록 화면 (`/eval/final-grade?tab=staff`): `1016 서비스1` 2차평가 `-` / 상태 `대기`
![목록 화면 대기 상태](./bug-003-list-pending.jpg)

### 증빙 2 — 상세 폼 화면 (`/eval/final-grade/form?mappingId=685&tab=staff`): 거짓 "제출된 상태" 배너
![상세 폼 거짓 제출 배너](./bug-003-form-false-submitted.jpg)

## 6. 1차 원인 추정 (Root Cause)
`FinalGradeController.java` (`getForm`, L270-285)에 **두 가지 결함**이 겹쳐 발생한다.

1. **1차 평가 데이터 복사 후 제출 여부 판정 (주원인):**
   ```java
   if (savedMap.isEmpty() && !managerEvalMap.isEmpty()) {
       savedMap.putAll(managerEvalMap); // 1차 팀장 평가(SUBMITTED)를 savedMap에 덮어씀
   }
   ```
   기본값 세팅을 위해 `managerEvalMap`을 `savedMap`에 복사한 뒤, 바로 아래에서 오염된 `savedMap`을 그대로 검사하므로 `SUBMITTED`로 오판된다.
2. **Java Stream `allMatch()` 빈 스트림(Vacuous Truth) & 누락 항목 미검사:**
   ```java
   boolean submitted = !targetIds.isEmpty() && savedMap.entrySet().stream()
       .filter(entry -> targetIds.contains(entry.getKey()))
       .allMatch(entry -> "SUBMITTED".equals(entry.getValue().getConfirmStatusCode()));
   ```
   `savedMap`이 비어 있어도(또는 일부 항목만 `SUBMITTED`여도) 필터링된 스트림의 `allMatch()`가 `true`를 반환하는 논리 결함이 존재한다.

## 7. 권장 조치 및 수정 후 회귀 검증 (Re-test)
- **권장 조치:** `managerEvalMap` 기본값 복사 **이전의 원본 `savedMap`**을 기준으로, 대상 항목 전체 존재 여부까지 포함해 판정하도록 수정한다.
  ```java
  boolean submitted = !targetIds.isEmpty() && targetIds.stream()
      .allMatch(id -> savedMap.containsKey(id)
          && "SUBMITTED".equals(savedMap.get(id).getConfirmStatusCode()));
  ```
- **재검증 결과 (Re-test):** *(수정 후 `1016 서비스1` 등 미제출 대상자 폼에서 배너 미노출 확인 예정)*
- **데이터 원복:** 읽기 전용 테스트로 DB 변경 없음
