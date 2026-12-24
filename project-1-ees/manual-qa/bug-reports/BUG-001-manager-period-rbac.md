# [BUG-001] [평가 차수] 팀장(`ROLE_MANAGER`) 계정으로 관리자 전용 차수 생성·삭제 가능 (인가 우회)

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-5`](https://siu4858.atlassian.net/jira/browse/SCRUM-5) |
| **연관 TC** | `EES-RBAC-002` |
| **Severity / Priority** | `Critical` · `Highest (P0)` |
| **상태** | `Closed (Done)` *(수정·재검증 완료)* |
| **발견일 / 재검증일** | 2026-12-21 / **2026-12-24 (`Pass`)** |
| **발견 환경** | Windows 11 / Chrome / 로컬 서버(`http://localhost:8080`) / 사번 `1001` (`ROLE_MANAGER`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 팀장 계정 사번 **`1001` (`ROLE_MANAGER`)** 로그인 상태
- 좌측 사이드바 `평가 기준 설정` 메뉴에는 `평가 차수 설정` 메뉴가 **미노출**되어 있음 (UI 메뉴 숨김 적용 상태)

## 2. 재현 절차 (Steps to Reproduce)
1. `ROLE_MANAGER` (`1001`) 계정으로 로그인한다.
2. 브라우저 주소창에 `http://localhost:8080/eval/periods`를 직접 입력해 접속한다.
3. 우측 상단 `신규 차수 생성` 버튼을 클릭해 테스트 전용 차수(`2029 정기 평가`, `2029-01-01 ~ 2029-01-31`)를 생성한다.
4. 생성된 차수 행의 `삭제(휴지통)` 버튼을 클릭해 삭제를 수행한다.

## 3. 기대 결과 (Expected Result)
- 관리자(`ROLE_ADMIN`) 전용 기능이므로 `/eval/periods` 페이지 접근 및 생성·수정·상태 전이·초기화·삭제 요청 시 **`403 Forbidden`**으로 차단되어야 한다.

## 4. 실제 결과 (Actual Result)
- 팀장 계정(`1001`)에서 `/eval/periods` 화면과 `신규 차수 생성` · `수정` · `초기화` · `삭제` 버튼이 모두 노출된다.
- 테스트 차수 생성(`POST /eval/periods` → `302`) 및 삭제(`POST /eval/periods/{id}/delete` → `302`, `"차수가 삭제되었습니다."`)가 차단 없이 성공한다.
- UI 메뉴 숨김에만 의존하고 백엔드 인가가 누락된 전형적인 **Broken Access Control (인가 우회)** 결함이다.

## 5. 증빙 자료 (고화질 GIF · 원본 PNG · MP4)
### 재현 GIF (Lanczos 1600w, 2-pass 최적화)
![재현 GIF](./bug-001-manager-period-rbac.gif)

### 핵심 증빙 원본 스틸 (DevTools Network 응답)
![네트워크 증빙](./bug-001-network-evidence.png)

- **재현 GIF:** [`bug-001-manager-period-rbac.gif`](./bug-001-manager-period-rbac.gif) (`1.48 MB`, `1600w` 고화질 팔레트 재생성)
- **고화질 비디오 (MP4):** [`bug-001-manager-period-rbac.mp4`](./bug-001-manager-period-rbac.mp4) (`0.68 MB`, `1920w` H.264 CRF 18 — Jira/Notion 첨부 권장)
- **핵심 순간 원본 PNG:** [`bug-001-network-evidence.png`](./bug-001-network-evidence.png) (`168 KB`, `2541×1358` 원본 무손실)
- **화면 내 확인 증거:** 우측 상단 `1001` 계정, 사이드바 메뉴 미노출, `2029 정기 평가` 생성·삭제 성공 배너, DevTools Network(`Fetch/XHR` + `Doc` + `Keep log`) 내 `periods` (`302`), `delete` (`302`, `htmx`) 응답

## 6. 1차 원인 추정 (Root Cause)
- **`EvaluationPeriodController.java`:** Javadoc 주석에는 `ADMIN` 전용으로 명시되어 있으나, 클래스 레벨 `@PreAuthorize("hasAnyRole('ADMIN', 'MANAGER', 'EXECUTIVE')")`로 과다 허용되어 있음.
- **`eval/periods/list.html`:** 생성·수정·초기화·삭제 버튼에 `ROLE_ADMIN` 권한 분기가 누락되어 있음.
- **확장 리스크:** 동일 패턴으로 `/reset`, `/transition` 엔드포인트 역시 팀장이 호출 가능하여 진행 중/마감 차수의 평가 데이터 영구 삭제 위험이 존재함.

## 7. 권장 조치 및 수정 후 회귀 검증 (Re-test)
- **권장 조치:**
  1. `EvaluationPeriodController` 클래스 또는 CUD/상태 전이/초기화 엔드포인트에 `@PreAuthorize("hasRole('ADMIN')")` 적용
  2. `eval/periods/list.html` 관리 버튼에 관리자 권한 체크(`sec:authorize="hasRole('ADMIN')"`) 추가
- **재검증 결과 (Re-test, 2026-12-24):** **`Pass` (`Closed / Done`)**
  - **수정 커밋:** [`uty-code/eval-project@384087b`](https://github.com/uty-code/eval-project/commit/384087b) (`EvaluationPeriodController` `@PreAuthorize("hasRole('ADMIN')")` 및 `dashboard.html` Quick Access 권한 분기 적용)
  - **단위 테스트:** `EvaluationPeriodControllerTest` 13건 Pass
  - **수동·자동화 재검증:** 팀장(`1001`) `/eval/periods` 접근 시 `"해당 페이지에 접근할 권한이 없습니다."` 차단 확인, `tests/test_rbac_regression.py` `xfail` 제거 후 Playwright 전체 **`13 passed, 0 xfailed, 0 failed`** 통과
  - **재검증 증빙:**

    ![BUG-001 재검증 차단 화면](./bug-001-retest-pass-403.png)
- **적용 완료 회귀 자동화:** Playwright `tests/test_rbac_regression.py` (`rbac` 마커, 정식 회귀 테스트 승격 완료)
