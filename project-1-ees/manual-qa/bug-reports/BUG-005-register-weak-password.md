# [BUG-005] [회원가입] 클라이언트 `minlength="4"` 우회 시 1자리 비밀번호 등록·DB 적재 가능 (서버 검증 누락)

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-9`](https://siu4858.atlassian.net/jira/browse/SCRUM-9) |
| **연관 TC** | `EES-AUTH-004` |
| **Severity / Priority** | `High` · `High (P1)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-21 / *(미완료)* |
| **발견 환경** | Windows 11 / Chrome & Playwright / 비인증 공개 페이지(`http://localhost:8080/register`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 비인증 상태에서 `http://localhost:8080/register` 접속 가능
- 테스트 입력 값: 이름 `QA비밀번호테스트`, 이메일 `qa.pwtest@example.com`, 전화번호 `010-9999-0001`, 부서 `관리부서`, 직급 `사원`, 입사일 `2026-12-21`, 비밀번호 `1`

## 2. 재현 절차 (Steps to Reproduce)
1. `http://localhost:8080/register`에 접속해 기본 정보를 입력한다.
2. `비밀번호`, `비밀번호 확인`에 각각 `1`을 넣고 제출 시 HTML5 검증(`이 텍스트를 4자 이상으로 늘리세요(현재 1자 사용 중).`)으로 차단되는 것을 확인한다.
3. Chrome DevTools `Elements` 탭에서 `#password` 및 `#passwordConfirm` 입력 요소의 **`minlength="4"`** 속성을 각각 제거한다.
4. `등록 신청하기` 버튼을 클릭한다.
5. 관리자 계정(`1000`)으로 로그인해 `http://localhost:8080/employees/pending`에서 DB 적재 여부를 확인한다.

## 3. 기대 결과 (Expected Result)
- 클라이언트(`minlength="4"`)를 우회하더라도 **서버에서 비밀번호 빈값/공백/최소 길이 정책을 검증**하여 거부하고, DB에 취약한 계정이 생성되지 않아야 한다.

## 4. 실제 결과 (Actual Result)
- **`POST /register` → `302`**로 정상 통과되며 초록 배너 **`"등록 신청이 완료되었습니다! 관리자 승인 후 로그인이 가능합니다."`**가 노출된다.
- 관리자 승인 대기 목록(`/employees/pending`) 확인 결과 **`QA비밀번호테스트`(`1043`, `1044`)가 실제 `PENDING` 상태로 DB에 적재**되었다.
- **탐색적 테스트 추가 발견 사항 (후속 티켓 후보):**
  1. **이메일·전화번호 중복 신청 미차단:** 동일 이메일(`qa.pwtest@example.com`)과 전화번호(`010-9999-0001`)로 2건(`1043`, `1044`)이 중복 적재됨.
  2. **승인/거절 버튼 URL 불일치:** `employees/pending.html`(L200, L208)의 버튼은 `/employees/pending/reject/{id}`(및 `/approve/{id}`)를 호출하나, 실제 `RegisterController.java`(L133, L168)는 `/employees/{empId}/reject`(및 `/approve`)로 매핑되어 있어 UI에서 `거절` 버튼 클릭 시 정상 처리되지 않음.

## 5. 증빙 자료 (고화질 GIF · MP4 · PNG 2종)

### 재현 GIF (Lanczos 1600w, 2-pass 최적화)
![재현 GIF](./bug-005-register-weak-password.gif)

### 증빙 1 — 회원가입 완료 화면 (`/register`): 성공 배너 + Network `register 302`
![회원가입 완료 및 Network 302](./bug-005-register-success.png)

### 증빙 2 — 관리자 승인 대기 목록 (`/employees/pending`): `1043`, `1044` 실제 DB 적재 확인
![관리자 승인 대기 목록 적재 확인](./bug-005-pending-list.png)

- **고화질 비디오 (MP4, `1920w`):** [`bug-005-register-weak-password.mp4`](./bug-005-register-weak-password.mp4) (`1.89 MB` — Jira/Notion 첨부 권장)
- **재현 GIF (`1600w`):** [`bug-005-register-weak-password.gif`](./bug-005-register-weak-password.gif) (`3.10 MB`)
- **원본 PNG 2종:** [`bug-005-register-success.png`](./bug-005-register-success.png), [`bug-005-pending-list.png`](./bug-005-pending-list.png)

## 6. 1차 원인 추정 (Root Cause)
- **`RegisterController.java` (`submitRegistration`, L55-85):** 전화번호·이메일은 정규식으로 서버 검증하지만, `password` 파라미터에는 빈값/공백/최소 길이 검증 로직이 전혀 없음.
- **`EmployeeServiceImpl.java` (`registerEmployee`, L146-170):** 성명·입사일·부서 null/blank만 체크하고 비밀번호 검증 없이 바로 `passwordEncoder.encode(employeeDto.password())` 수행 후 INSERT.
- **`register.html` (L172-184):** 클라이언트 측 HTML5 `minlength="4"` 속성에만 의존.

## 7. 권장 조치 및 테스트 데이터 정리
- **권장 조치:**
  1. `RegisterController` / `EmployeeServiceImpl`에 비밀번호 빈값·공백·최소 길이(예: 8자 이상 또는 정책 기준 최소 4~8자) 서버 검증 추가
  2. (후속) 동일 이메일 중복 신청 차단, `pending.html` 승인/거절 `hx-post` URL을 `RegisterController` 매핑과 일치하도록 수정
- **테스트 데이터 정리:** 관리자 세션의 실제 백엔드 엔드포인트(`POST /employees/1043/reject`, `POST /employees/1044/reject`)로 테스트 신청 건 2건 거절 처리하여 원복 확인 완료.
