# EES 성능·부하·동시성 테스트 실측 리포트 (`k6`)

| 항목 | 내용 |
| :--- | :--- |
| **검증 일시** | 2026-12-27 |
| **실행 도구** | `k6 v2.0.0` (`windows/amd64`), Docker MSSQL 2022 (`EES_LOCAL`), Java 21 (Virtual Threads) |
| **대상 빌드** | `uty-code/eval-project` 로컬 JAR (`eval-0.0.1-SNAPSHOT.jar`, `SPRING_PROFILES_ACTIVE=local`) |
| **DB 격리** | 공용 개발 DB(`SKUEDU`, `dev`) 미사용 · 임시 Docker 컨테이너(`ees_qa_mssql`, 호스트 `11433:1433`) + [`ci-seed/qa-seed.sql`](../ci-seed/qa-seed.sql) |
| **선행 회귀 검증** | DB 정합성 **0건** · Newman API **`25 req / 37 assert (100% Pass)`** · Playwright E2E **`13 passed / 0 failed`** |

> **보안 안내:** 모든 계측 및 재현 시 테스트 계정 비밀번호는 `.env`에서 실행 세션 환경변수로만 주입했으며 저장소에 기록하지 않았습니다.

---

## 1. 기존 벤치마크의 False Positive 진단 및 QA 스위트 설계

기존 `eval-project` 내 `eval/benchmarks/k6-concurrency.js`에는 두 가지 구조적 허점이 존재했습니다.

1. **CSRF 토큰(`_csrf`) 미전송:** Spring Security Form Login 환경에서 `_csrf` 없이 `POST /login`을 호출하고 `302` 여부만 판별하면, 인증 실패(`/login?error`)·CSRF 차단 응답이 정상으로 오판될 위험이 있습니다.
2. **k6 기본 쿠키 리셋 함정 (자체 검증 중 재발견):** k6는 기본적으로 매 iteration 시작 시 VU별 쿠키 저장소를 초기화합니다. 본 QA 스위트 초안 실행 시 `assertAuthenticatedHtml` 이중 단언이 **1회차 통과 후 2회차부터 `/login` 리다이렉트**를 즉시 검출해냈습니다(`dashboard: pass 3 / fail 81`). 이를 **`noCookiesReset: true`** 적용으로 해결해 100% 인증된 실제 비즈니스 트래픽만 계측했습니다.

| 방지 장치 | 구현 위치 | 차단하는 False Positive |
| :--- | :--- | :--- |
| `_csrf` 자동 추출 + `Location` 이탈 단언 | `lib/auth.js` (`loginWithCsrf`) | 오답 비밀번호·CSRF 실패 `302 -> /login?error` |
| HTML 본문 인증 이중 단언 | `lib/auth.js` (`assertAuthenticatedHtml`) | 세션 만료 후 `200 /login` 또는 Whitelabel 오류 페이지 |
| `noCookiesReset: true` | `scripts/*.js` (`options`) | 2회차 이후 비인증 상태로 `/login`만 반복 타격 |
| 쓰기 결과·DB 교차 검증 분리 | `load-deadline.js`, `stress-concurrency.js` + `sqlcmd` | HTTP `302`/`200` 뒤에 숨은 낙관적 락 충돌·중복 INSERT |

---

## 2. CI Quality Gate용 Smoke 테스트 결과 (`scripts/smoke.js`)

- **설정:** `3 VUs`, `15s`, 역할별 계정(`1000`, `1001`, `1011`, `1041`) 세션 유지 후 `/internal-monitor/health`, `/dashboard`, 역할별 핵심 화면 호출
- **Threshold:** `http_req_failed == 0`, `checks == 100%`, `p(95) < 500ms`

| 지표 | 실측값 | 기준 | 판정 |
| :--- | :---: | :---: | :---: |
| 총 요청 수 / TPS | `249 reqs` / **`16.14 req/s`** | - | - |
| HTTP 실패율 (`http_req_failed`) | **`0.00%`** (`0 / 249`) | `== 0%` | **Pass** |
| Check 통과율 (`checks`) | **`100.00%`** (`573 / 573`) | `== 100%` | **Pass** |
| 평균(`avg`) / 중앙값(`med`) | `22.60ms` / `25.88ms` | - | - |
| `p(90)` / **`p(95)`** / `p(99)` | `35.72ms` / **`38.52ms`** / `60.97ms` | `p(95) < 500ms` | **Pass** |

---

## 3. 평가 마감 피크 부하: `Baseline vs Tuned` 비교 (`scripts/load-deadline.js`)

- **트래픽 모델:** `ramping-vus` 총 `50s` (`0→10 (10s) → 25 (15s) → 25 유지 (15s) → 0 (10s)`)
- **혼합 비율:** **Read `70%`** (`/dashboard` → `/eval/my-evaluation` → `/wizard`) / **Write `30%`** (`_csrf` 및 현재 `version_*` 추출 → `POST /eval/my-evaluation/submit`)
- **비교 조건:**
  - **Baseline (`local` 기본값):** `thymeleaf.cache=false`, HikariCP 기본(`max=10`), MyBatis `StdOutImpl`, `logging.level.com.ees.eval=DEBUG`
  - **Tuned (운영 유사 옵션):** `thymeleaf.cache=true`, HikariCP `max=20 / min-idle=5`, MyBatis `NoLoggingImpl`, `logging.level.com.ees.eval=INFO`

| 지표 | Baseline (`local` 기본) | Tuned (운영 유사) | 변화율 |
| :--- | :---: | :---: | :---: |
| 총 요청 수 / Iteration | `6,065 reqs` / `2,005 iters` | **`6,320 reqs` / `2,090 iters`** | `+4.2%` |
| 처리량 (**TPS**, `http_reqs/s`) | `121.30 req/s` | **`125.80 req/s`** | **`+3.7%`** |
| 평균 응답 시간 (`avg`) | `33.29ms` | **`27.99ms`** | **`-15.9%`** |
| 중앙값 (`med`) | `29.87ms` | **`25.69ms`** | **`-14.0%`** |
| `p(90)` | `45.16ms` | **`36.94ms`** | **`-18.2%`** |
| **`p(95)`** | `55.38ms` | **`41.94ms`** | **`-24.3%`** |
| **`p(99)`** | `78.44ms` | **`57.98ms`** | **`-26.1%`** |
| HTTP 실패율 (`http_req_failed`) | **`0.00%`** (`0 / 6,065`) | **`0.00%`** (`0 / 6,320`) | 동일 |
| Check 통과율 (`checks`) | **`100.00%`** (`18,095 / 18,095`) | **`100.00%`** (`18,860 / 18,860`) | 동일 |
| 쓰기 성공률 (`submit_success_rate`) | `92.59%` (`600 / 648`) | `89.98%` (`566 / 629`) | `-2.61%p` |
| **낙관적 락 충돌 건수** | `48건` (`500 에러 0건`) | `63건` (`500 에러 0건`) | `+15건` |

> **해석 인사이트:**
> 1. Thymeleaf 템플릿 캐시 활성화·MyBatis 콘솔 SQL 로깅 제거·HikariCP 풀 확장만으로 **꼬리 지연(`p95` `-24.3%`, `p99` `-26.1%`)이 가장 크게 개선**되었습니다.
> 2. Tuned 환경에서는 처리 속도가 빨라지며 동일 매핑(`642..646`)을 공유하는 25 VU의 동시 쓰기 경합 밀도가 소폭 증가해 낙관적 락 충돌 안내가 `48 → 63건`으로 늘었습니다. **기존 Update 경로(`642..646`)에서는 낙관적 락이 HTTP `500` 없이 정상 작동**했습니다.

---

## 4. 스트레스 & `R-06` 최초 Insert 동시성 경합 실측 (`scripts/stress-concurrency.js`)

### 4-1. Read Spike (`60 VUs`, 최대 `70 VUs` 동시)
| 지표 | 실측값 |
| :--- | :---: |
| 총 요청 수 / TPS | `10,400 reqs` / **`188.72 req/s`** |
| HTTP 실패율 / Check 통과율 | **`0.00%`** (`0 / 10,400`) / **`100.00%`** (`30,920 / 30,920`) |
| `avg` / `med` / `p(90)` / **`p(95)`** / **`p(99)`** / `max` | `42.29ms` / `38.40ms` / `64.43ms` / **`74.30ms`** / **`118.90ms`** / `316.71ms` |

### 4-2. 🚨 핵심 결함 실증: `R-06` 최초 Insert 경합 시 **무음 데이터 중복 적재 (Silent Data Corruption)**

- **조건:** `evaluations_51`에 초기 행이 **`0건`**인 `mapping_id = 647` (`emp_id = 1016`, DX서비스팀 평가 요소 `255~258`)에 대해 **`10개 VU`가 동시에 최초 제출 (`POST /eval/my-evaluation/submit`)**
- **HTTP 응답 결과:** **`10 / 10` 모두 HTTP `302 -> /eval/my-evaluation` 성공 (`HTTP 500 = 0건`)**
- **실행 직후 MSSQL `Query #5` 교차 검증 결과:**

| `mapping_id` | `element_id` | 기대 행 수 | 실제 적재 행 수 (`dup_eval_cnt`) | `min_ver` | `max_ver` |
| :---: | :---: | :---: | :---: | :---: | :---: |
| `647` | `255` | `1` | **`10`** | `1` | `1` |
| `647` | `256` | `1` | **`10`** | `1` | `1` |
| `647` | `257` | `1` | **`10`** | `1` | `1` |
| `647` | `258` | `1` | **`10`** | `1` | `1` |

- **근본 원인:**
  - `Update` 경로는 `version` 기반 낙관적 락으로 방어되지만, **`Insert` 경로에는 DB 레벨 `UNIQUE (mapping_id, element_id)` 제약이 없습니다.** (`eval-schema.sql`의 `evaluations_51` 참고)
  - 따라서 HTTP 상태 코드만 검사하는 부하 테스트는 `100% Pass`로 보이지만, 실제로는 **정상 `4행` 대신 `40행`이 중복 적재**되어 평가 집계·조회 정합성이 깨집니다.
- **권장 조치:**
  1. `evaluations_51`에 **`UNIQUE INDEX (mapping_id, element_id) WHERE is_deleted = 'n'`**(MSSQL Filtered Unique Index) 추가
  2. 애플리케이션 `Upsert` 로직을 **`MERGE` / 중복 키 예외(`DuplicateKeyException`) 캐치 후 재시도 또는 안내 메시지 반환** 구조로 보완
  3. 부하·동시성 테스트 후 반드시 `db-validation/mssql-integrity-checks.sql` `Query #5`를 자동 게이트로 실행

---

## 5. 테스트 한계 및 참고 사항

- **단일 로컬 머신 계측:** WAS(`java`)와 DB(`Docker MSSQL`)가 동일 호스트 자원을 공유하며 루프백(`localhost`)으로 통신하므로, 실제 운영망의 WAN 지연·TLS·다중 인스턴스 분산 경합과는 차이가 있습니다.
- **재현성 보장:** 본 계측에 사용한 `qa-seed.sql`, `k6` 스위트 3종, `mssql-integrity-checks.sql`은 [`.github/workflows/ci-quality-gate.yml`](../../.github/workflows/ci-quality-gate.yml)에 통합되어 GitHub Actions에서도 동일하게 재현됩니다.
