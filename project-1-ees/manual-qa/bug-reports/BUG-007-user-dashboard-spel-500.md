# [BUG-007] [일반 사원 대시보드] 과거 평가 이력이 있는 일반 사원(`ROLE_USER`) 로그인 시 Thymeleaf SpEL 필드 불일치로 HTTP 500 크래시 및 검정 화면 노출

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | [`SCRUM-11`](https://siu4858.atlassian.net/jira/browse/SCRUM-11) |
| **연관 TC** | `EES-AUTH-001` |
| **Severity / Priority** | `Critical` · `Highest (P0)` |
| **상태** | `Open (To Do)` *(수정 전)* |
| **발견일 / 재검증일** | 2026-12-23 / *(미완료)* |
| **발견 환경** | Windows 11 / Chromium (Playwright E2E) / 로컬 서버(`http://localhost:8080`) / 사번 `1011` (`ROLE_USER`) |

---

## 1. 사전 조건 (Pre-conditions)
- 로컬 서버(`http://localhost:8080`) 정상 기동 상태
- 과거 확정 평가 이력(`COMPLETED` / `CLOSED` 차수의 `final_grades_51`)이 1건 이상 존재하는 일반 사원 계정(`1011`, `ROLE_USER`) 존재

## 2. 재현 절차 (Steps to Reproduce)
1. `http://localhost:8080/login` 접속 후 일반 사원 계정 **`1011` (`ROLE_USER`)**으로 로그인한다.
2. 로그인 성공 후 자동 리다이렉트되는 **`/dashboard`** 화면을 확인한다.
3. *(자동화 재현)* `project-1-ees/e2e-playwright` 디렉터리에서 아래 명령을 실행한다.
   ```powershell
   .\.venv\Scripts\pytest.exe tests/test_auth.py -k "1011" --headed
   ```

## 3. 기대 결과 (Expected Result)
- `MainController`가 일반 사원용 대시보드(`dashboard_emp.html`)를 정상 렌더링하여 **`나의 대시보드`** 헤더, 자가평가/다면평가 진행 카드, 과거 평가 이력 표가 정상 표시되어야 한다.

## 4. 실제 결과 (Actual Result)
- 로그인 인증 자체는 성공해 `http://localhost:8080/dashboard`로 이동한다.
- 그러나 템플릿 렌더링 도중 `SpelEvaluationException` (HTTP 500)이 발생하여 다크 테마 검정 배경만 노출되고 **`나의 대시보드`** 화면이 전혀 표시되지 않는다.
- Playwright E2E(`test_auth.py`)에서 `get_by_role("heading", name="나의 대시보드")` 탐색이 타임아웃(`5000ms`)으로 실패하며 결함이 자동 검출되었다. (현재 `pytest.mark.xfail`로 회귀 추적 중)

## 5. 1차 원인 추정 (Root Cause)
- **`DashboardDtos.java` (L48-52):** Java 21 Record `MyRecentGradeDTO(String periodName, String grade)`는 **camelCase** 필드명 `periodName`을 사용한다.
- **`DashboardMapper.xml` (L123-133):** `ep.period_name as periodName`으로 DTO에 정상 매핑한다.
- **`templates/dashboard_emp.html` (L194):**
  ```html
  <td class="py-3 fw-medium" th:text="${history.period_name}">2025년 하반기 평가</td>
  ```
  snake_case(`period_name`)를 참조하고 있어, `empStats.myRecentGrades`가 1건 이상 존재할 때 Thymeleaf SpEL 평가 실패(`Property or field 'period_name' cannot be found on object of type '...MyRecentGradeDTO'`)로 HTTP 500 크래시가 발생한다. (기존 `Map` 기반에서 Java Record로 리팩토링 시 템플릿 1곳이 누락된 전형적인 회귀 결함)

## 6. 권장 조치
- `templates/dashboard_emp.html` L194의 `${history.period_name}`을 `${history.periodName}`(또는 `${history.periodName()}`)으로 수정
- 수정 배포 후 `project-1-ees/e2e-playwright/tests/test_auth.py`의 `USER (1011)` `xfail` 마크를 제거해 정식 회귀 테스트로 승격
