# EES API Testing (Postman + Newman)

`eval-project`의 핵심 API를 UI와 분리해 검증하고, 정상(Positive) 케이스뿐 아니라 **인증(401)·권한(403)·입력 예외·상태 전이 규칙**을 Spring Security Form Login + CSRF 환경에서 자동 검증(Assertion)합니다.

## 파일 구성
- `postman/ees-api-collection.json` : Postman v12.42.2에서 구축·Export한 Collection v2.1 (6개 폴더, **25개 요청**, **25개 test-script**, **37개 Assertion**)
- `postman/ees-local.environment.example.json` : 환경변수 예시 파일 (민감 정보 미포함)
- `postman/ees-local.environment.json` : 로컬 실행용 환경 파일 *(gitignored)*

## 포함된 테스트 폴더 (6개 폴더 · 25개 요청)
| 폴더 | 검증 범위 / 연관 TC | 핵심 검증 포인트 |
| :--- | :--- | :--- |
| `01. Health & Unauthenticated` | 헬스체크 · 비인증 접근 차단 | `/internal-monitor/health` `200 UP` (`components` 미노출), XHR 비인증 `401` |
| `02. Auth & Validation` | `EES-AUTH-002` | `GET /login` `_csrf` 자동 추출, 오답 비밀번호 `302 -> /login?error=invalid` + 스택트레이스 미노출 |
| `03. RBAC - ROLE_USER (1011)` | `EES-RBAC-001` | 일반 사원 로그인 → `/eval/periods`, `/eval/evaluators` `403 Forbidden` → `POST /logout` 세션 격리 |
| `04. MANAGER (1001)` | `SCRUM-10` 대조 · `EES-EVAL-005` | 팀장 `/eval/evaluators/validate` `403` 차단(파괴적 초기화 허용과의 모순 증명), `score_243=abc` 500 미발생·오류 알림 확인 |
| `05. EXECUTIVE (1041)` | `EES-RBAC-005` | 임원 `/eval/my-evaluation` `403 Forbidden` 차단 → 로그아웃 |
| `06. ADMIN (1000)` | `EES-RBAC-004` · `EES-PERIOD-001~003` | 관리자 자가평가 제출 `403`, 역전 일정 차단, `PLANNED -> CLOSED` 건너뛰기 차단, 중복 `IN_PROGRESS` 차단 → 로그아웃 |

## 실행 방법 (Newman CLI — Node.js `npx` 활용)
Postman v12는 보안상 환경변수를 비공개(로컬 전용)로 Export하므로, `ees-local.environment.example.json`을 복사한 `ees-local.environment.json`에 `userPassword` · `adminPassword`를 로컬 설정하거나 `--env-var` 옵션으로 실행 시점에 주입합니다.

```powershell
cd project-1-ees/api-testing

# 환경 파일 복사 (.env 및 ees-local.environment.json은 gitignored)
Copy-Item postman/ees-local.environment.example.json postman/ees-local.environment.json
# ees-local.environment.json을 열어 userPassword, adminPassword 실제 값 입력

# 기본 실행 (CLI)
npx newman run postman/ees-api-collection.json -e postman/ees-local.environment.json --env-var "baseUrl=http://localhost:8080"

# JSON 리포트 출력 포함
npx newman run postman/ees-api-collection.json -e postman/ees-local.environment.json --env-var "baseUrl=http://localhost:8080" -r cli,json --reporter-json-export reports/newman-result.json
```

## 최종 실행 결과 (2026-12-22)
- **iterations:** `1` (`0 failed`)
- **requests:** **`25`** (`0 failed`)
- **test-scripts:** **`25`** (`0 failed`)
- **assertions:** **`37`** (`0 failed`, 통과율 **100%**)
- **total run duration:** **`3.6s`** (평균 응답 시간 **`135ms`**, min `3ms` / max `361ms`)
- **data received:** `454.63kB`

## 실행 중 발견된 특이사항 (QA 인사이트)
1. **`EES-EVAL-005` 내부 예외 메시지 노출:** `score_243=abc` 전송 시 HTTP `500` 에러는 방지되나, 사용자 친화적 문구 대신 Java 내부 예외 메시지(`For input string: "abc"`)가 그대로 경고 배너에 노출됨 (개선 권장).
2. **테스트 계정 상태 불일치:** `eval-project/README.md`에 안내된 일반 사원 계정 `1002`(이영희)가 DB에서 `RETIRED` 상태로 변경되어 `/login?error=retired`가 반환되므로, 활성 `ROLE_USER` 계정인 `1011`(전략1)을 사용함.
3. **테스트 격리 (`Test Isolation`):** 각 역할 폴더 끝에 `X-CSRF-TOKEN` 헤더를 포함한 `POST /logout`을 배치하고 `"성공적으로 로그아웃되었습니다"` 본문까지 검증해 세션 잔존으로 인한 `401 -> 403` 오염과 `200` 오류 페이지 거짓 통과(False Positive)를 방지함.
