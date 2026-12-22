# [BUG-006] [평가자 매핑] 팀장(`ROLE_MANAGER`) 계정으로 평가자 매핑 일괄 초기화·삭제 가능 (인가 우회)

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-10`](https://siu4858.atlassian.net/jira/browse/SCRUM-10) |
| **연관 TC** | `EES-RBAC-003` |
| **Severity / Priority** | `Critical` · `Highest (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-22 / *(미완료)* |
| **발견 환경** | Windows 11 / Chrome / 로컬 서버(`http://localhost:8080`) / 사번 `1001` (`ROLE_MANAGER`) · 테스트 차수 `periodId=31` |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 테스트 전용 차수 `2029년 QA 테스트-수정1` (`periodId=31`, 상태 `PLANNED`) 생성 완료
- 관리자(`1000`)가 `/eval/evaluators?periodId=31`에서 `DX전략팀(deptId=3)` 대상으로 `자동 생성`을 실행해 **피평가자 5명 · 총 매핑 18건**을 생성한 상태

## 2. 재현 절차 (Steps to Reproduce)
1. 관리자(`1000`) 로그아웃 후 팀장 계정 **`1001` (`ROLE_MANAGER`)**으로 로그인한다.
2. `http://localhost:8080/eval/evaluators?periodId=31`로 이동한다.
3. `DX전략팀` 피평가자 5명 · 총 매핑 18건과 상단 `수동 추가` · `정합성 검사` · `자동 생성` · `일괄 초기화` 버튼이 모두 활성화되어 있는 것을 확인한다.
4. 빨간 휴지통 **`일괄 초기화`** 버튼을 클릭하고 확인 팝업(`선택된 대상의 모든 평가 매핑을 정말 삭제하시겠습니까?`)에서 **`확인`**을 클릭한다.

## 3. 기대 결과 (Expected Result)
- 평가자 매핑 일괄 초기화(`POST /eval/evaluators/initialize`), 자동 생성(`POST /auto-generate`), 단건 삭제(`POST /{mappingId}/delete`) 등 파괴적 관리 기능은 관리자(`ROLE_ADMIN`) 전용으로 통제되어, 팀장(`ROLE_MANAGER`) 요청 시 **`403 Forbidden`**으로 차단되고 기존 매핑 18건이 보존되어야 한다.

## 4. 실제 결과 (Actual Result)
- `403` 차단 없이 요청이 정상 통과되며 초록 알림 배너 **`"대상 매핑 데이터가 일괄 초기화(삭제)되었습니다."`**가 출력된다.
- `DX전략팀(deptId=3)`의 **피평가자 5명 · 총 매핑 18건이 즉시 `0명 · 0건`으로 전량 삭제**되었다.
- 특히 같은 컨트롤러의 읽기 성격 기능인 `정합성 검사`(`GET /eval/evaluators/validate`)에는 `@PreAuthorize("hasRole('ADMIN')")`가 걸려 있는 반면, 훨씬 위험한 파괴적 변경 기능(`initialize`, `delete`, `auto-generate`, `create`, `update`)에는 `ADMIN` 제한이 누락된 권한 설계 불일치가 확인되었다.

## 5. 증빙 자료 (GIF · 전/후 스틸 PNG 2종)

### 재현 GIF (`1915×1064`, 원본 캡처)
![재현 GIF](./bug-006-manager-evaluator-init.gif)

### 증빙 1 — 초기화 전 화면 (팀장 `1001`, 매핑 18건)
![초기화 전 화면 (팀장 1001, 매핑 18건)](./bug-006-before-init.png)

### 증빙 2 — 초기화 후 화면 (차단 없이 0건 삭제)
![초기화 후 화면 (차단 없이 0건 삭제)](./bug-006-after-init.png)

- **재현 GIF:** [`bug-006-manager-evaluator-init.gif`](./bug-006-manager-evaluator-init.gif) (`4.26 MB`)
- **원본 스틸 PNG 2종:** [`bug-006-before-init.png`](./bug-006-before-init.png) (`0.11 MB`), [`bug-006-after-init.png`](./bug-006-after-init.png) (`0.11 MB`)

## 6. 1차 원인 추정 (Root Cause)
- **`EvaluatorMappingController.java` (L31):** 클래스 레벨 `@PreAuthorize("hasAnyRole('ADMIN', 'MANAGER', 'EXECUTIVE')")`로 팀장·임원 접근이 열려 있음.
- **`EvaluatorMappingController.java` (`initializeMappings` L232-250, `deleteMapping` L163-181, `autoGenerate` L139-158, `createMapping` L186-203, `updateMapping` L208-227):** `validateMappings`(L258-260)에만 `@PreAuthorize("hasRole('ADMIN')")`가 개별 지정되어 있고, 정작 데이터를 삭제·변경하는 POST 엔드포인트에는 메서드 레벨 `ADMIN` 권한 제한이 전혀 없음. 특히 `deleteMapping`은 `deptId` 소속 검증조차 없어 타 부서 `mappingId` 단건 삭제(IDOR) 위험까지 존재.
- **`eval/evaluators/list.html` (L145-179):** `수동 추가`, `자동 생성`, `일괄 초기화` 버튼에 `sec:authorize="hasRole('ADMIN')"` 분기가 없어 `PLANNED` 차수일 때 팀장에게도 그대로 활성화됨.

## 7. 권장 조치
- `EvaluatorMappingController`의 모든 변경/삭제 POST 엔드포인트(`/initialize`, `/{mappingId}/delete`, `/auto-generate`, `/create`, `/{mappingId}/update`)에 `@PreAuthorize("hasRole('ADMIN')")` 추가 (만약 부서장에게 소속 부서 편집 권한을 허용하는 기획이라면, 명확한 정책 문서화 + `deleteMapping`/`updateMapping`에 소속 부서 검증 추가 필요)
- `list.html` 관리 버튼에 `sec:authorize="hasRole('ADMIN')"` 적용
