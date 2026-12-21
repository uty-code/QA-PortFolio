# [BUG-004] [최종 등급] 임원 간 URL `mappingId` 변조로 타 본부 피평가자 열람·수정 폼 접근 가능 (IDOR)

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-8`](https://siu4858.atlassian.net/jira/browse/SCRUM-8) |
| **연관 TC** | `EES-RBAC-006` |
| **Severity / Priority** | `Critical` · `Highest (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-21 / *(미완료)* |
| **발견 환경** | Windows 11 / Chrome & Playwright Chromium / 로컬 서버(`http://localhost:8080`) / 임원 사번 `1041` (`ROLE_EXECUTIVE`, DX본부장), 비담당 대상 `1021 인사1` (`경영지원본부 인사팀`, `mappingId=697`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 임원 계정 사번 **`1041` (`ROLE_EXECUTIVE`)** 로그인 상태
  - `1041`의 담당 평가 대상은 **`DX서비스팀`(5명) · `DX전략팀`(4명) 총 9명**으로 제한되어 있음
- 대조 대상: 경영지원본부 `인사팀` 소속 사번 **`1021` `인사1`** (`mappingId=697`, 관리자 계정에서만 목록 노출 확인)

## 2. 재현 절차 (Steps to Reproduce)
1. 임원 계정(`1041`)으로 로그인 후 `http://localhost:8080/eval/final-grade?tab=staff`에 접속하여 대상자 목록에 `인사1`(`인사팀`)이 없음을 확인한다.
2. 로그인 세션을 유지한 채 주소창에 `http://localhost:8080/eval/final-grade/form?mappingId=697&tab=staff`를 직접 입력해 이동한다.
3. HTTP 응답 상태 코드와 노출되는 피평가자 정보 및 입력 폼 활성화 여부를 확인한다. *(데이터 제출·변경은 수행하지 않음)*

## 3. 기대 결과 (Expected Result)
- `mappingId=697`은 로그인한 임원(`1041`)에게 배정된 평가가 아니므로 **`403 Forbidden`**으로 차단되어야 하며, 타 본부 피평가자의 평가 점수·코멘트가 노출되지 않아야 한다.

## 4. 실제 결과 (Actual Result)
- **`HTTP 200 OK`** 응답과 함께 접근 차단 없이 타 본부 직원 **`인사1`**의 최종 등급 확정 폼이 그대로 열린다.
- **민감 평가 정보 노출:**
  - 자가평가(항목 `a`, 가중치 100%): `94점 - 직무 목표를 충실히 달성하고 팀 내 협업에 적극 기여함`
  - 1차 평가자(부서장): `87점 - 직무 목표를 충실히 달성하고 팀 내 협업에 적극 기여함`
- **수정 가능 상태 노출:** `score_256`(`"87"`), `comment_256` 입력란과 `다음 단계 (역량 평가)` 버튼이 모두 활성화(`disabled: false`)되어 있어 수정·제출까지 가능한 위험 상태이다.
- **추가 확인:** `1001` 팀장의 **`SELF` 자가평가 매핑(`mappingId=641`)** 역시 `1041` 계정에서 `HTTP 200 OK`로 최종 등급 확정 폼이 열림을 확인했다. (원래 `1041`의 김철수 2차 평가 링크는 `mappingId=646`)

## 5. 증빙 자료 (3단계 대조 영상 MP4·GIF + 원본 PNG 3종)

### 3단계 재현 GIF (STEP 1 관리자 소속 확인 → STEP 2 임원 비담당 확인 → STEP 3 IDOR 열람)
![3단계 IDOR 재현 GIF](./bug-004-final-grade-idor.gif)

- **고화질 비디오 (MP4, `1600×900` 상단 단계·URL 바 포함):** [`bug-004-final-grade-idor.mp4`](./bug-004-final-grade-idor.mp4) (`2.64 MB` — Jira/Notion 첨부 권장)
- **재현 GIF (`1440w` 4fps 2-pass 최적화):** [`bug-004-final-grade-idor.gif`](./bug-004-final-grade-idor.gif) (`9.70 MB`)

### 증빙 1 — 관리자 `1000` 전체 화면 (`/eval/final-grade?tab=staff&keyword=인사1`): `1021 인사1` = **`인사팀`** 소속 확인
![관리자 1000 인사1 소속 확인](./bug-004-admin-insa1-dept.png)

### 증빙 2 — 임원 `1041` 전체 담당 목록 (`/eval/final-grade?tab=staff`): `DX서비스팀`(5) · `DX전략팀`(4) 총 9명 전원 (`인사1` 없음)
![임원 1041 담당 목록](./bug-004-executive-1041-list.png)

### 증빙 3 — 임원 `1041` URL 직접 접근 (`/eval/final-grade/form?mappingId=697&tab=staff`): `HTTP 200 OK`, 타 본부 `인사1` 폼 열람
![타 본부 인사1 IDOR 폼 열람](./bug-004-idor-other-hq-form.png)

## 6. 1차 원인 추정 (Root Cause)
- **`FinalGradeController.java` (`getForm`, L189-205 / `submitForm`, L360-421):**
  - `ROLE_ADMIN` 예외를 제외하고 로그인한 임원(`executiveEmpId`)이 해당 `mappingId`의 실제 평가자(`mapping.evaluatorId()`)인지 검증하는 로직이 누락되어 있음.
  - `mapping.relationTypeCode()`이 `"EXECUTIVE"`인지에 대한 유형 검증도 누락되어 `SELF` 매핑(`mappingId=641`)까지 2차 평가 폼으로 열림.

## 7. 권장 조치 및 수정 후 회귀 검증 (Re-test)
- **권장 조치:** `getForm()` 및 `submitForm()` 초입에 공통 소유권·유형 검증 추가:
  - `!isAdmin && (!mapping.evaluatorId().equals(currentEmpId) || !"EXECUTIVE".equals(mapping.relationTypeCode()))` 인 경우 `AccessDeniedException` (`403 Forbidden`) 발생
- **재검증 결과 (Re-test):** *(수정 후 `1041` → `mappingId=697`, `641` 접근 시 `403` 차단 확인 예정)*
- **데이터 원복:** 읽기 전용 테스트로 DB 변경 없음
