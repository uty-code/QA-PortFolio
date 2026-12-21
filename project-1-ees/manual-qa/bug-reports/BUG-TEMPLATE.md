# [BUG-XXX] [모듈명] 결함 한 줄 요약

| 항목 | 내용 |
| :--- | :--- |
| **Jira Key** | *(예: EES-1)* |
| **Severity / Priority** | `Critical / High / Medium / Low` · `P0 / P1 / P2 / P3` |
| **상태** | `Open` → `In Progress` → `Resolved` → `Re-test` → `Closed` |
| **발견일 / 재검증일** | YYYY-MM-DD / *(미완료)* |
| **발견 환경** | OS / 브라우저 버전 / 앱 커밋 또는 버전 / 계정 권한 |

---

## 1. 사전 조건 (Pre-conditions)
- *(예: `ROLE_EMPLOYEE` 계정으로 로그인, 평가 차수 `IN_PROGRESS` 상태)*

## 2. 재현 절차 (Steps to Reproduce)
1. *(단계 1)*
2. *(단계 2)*
3. *(단계 3)*

## 3. 기대 결과 (Expected Result)
- *(요구사항/정책 기준 정상 동작)*

## 4. 실제 결과 (Actual Result)
- *(실제로 관찰된 오동작)*

## 5. 증빙 자료 (GIF / 스크린샷)
- 재현 GIF: *(링크 또는 `./assets/bug-xxx.gif`)*
- DevTools Console / Network 캡처: *(링크 또는 `./assets/bug-xxx-net.png`)*

## 6. 1차 원인 추정 (DevTools / API / SQL)
- **HTTP Status / Endpoint:** *(예: `POST /...` → `500 Internal Server Error`)*
- **응답 Payload / 에러 로그:**
  ```text
  (여기에 핵심 에러 로그 발췌)
  ```
- **SQL 조회 결과 (해당 시):** *(정합성 위반 데이터 여부)*

## 7. 수정 후 회귀 검증 (Re-test)
- 수정 커밋 / 조치 내용:
- 재검증 결과: `Pass / Fail`
- 추가한 회귀 TC / 자동화 테스트 파일:
