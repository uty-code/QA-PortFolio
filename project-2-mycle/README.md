# Project 2 — 마이클(Mycle) 상용 모바일 앱 블랙박스 & AI 챗봇 QA 분석

> **Notion 상세 페이지:** [[Project 2] 마이클(Mycle) — 상용 모바일 앱 블랙박스 & AI 챗봇 QA 분석](https://overjoyed-manager-d6d.notion.site/Project-2-Mycle-AI-QA-440072048a6581dc9cd2c530f3d8a253)  
> **대상 서비스:** 마이클(Mycle) iOS 상용 앱 (`iPhone 15` 실기기, 2026.10.22 테스트 · Mycle `v2026.10.04`)

기획서·소스코드를 알 수 없는 **실제 상용 모바일 앱**을 사용자 관점에서 블랙박스 테스트하여, **화이트박스 중심인 Project 1 (`EES`)을 보완하는 객관적 검증 사례**입니다.

---

## 1. 산출물 구성

- **명세 기반 블랙박스 테스트 케이스 (25건):** [`test-cases/mycle-test-cases.csv`](./test-cases/mycle-test-cases.csv) (`UTF-8 BOM`)
  - 온보딩 · 차량번호/소유자명 검증 · 번호 없이 등록 · 맞춤 관리/혜택 쿠폰 · 직접 입력(`Functional 8` · `EP 7` · `State Transition 7` · `Decision Table 2` · `BVA 1`)
  - 실행 결과: **`Pass 24` / `Fail 1` (`MYCLE-TC-025` → `MYCLE-BUG-004` 도출)**
- **탐색적 테스트 및 실전 결함 리포트 (4건) & 재현 GIF / 원본 영상:**
  - `MYCLE-BUG-001 ~ 003`은 명세 기반 TC 25건 외 **탐색적 테스트**(예약 퍼널 · iOS 연속 터치 · AI 챗봇 키워드 조합)로 도출되었으며, `MYCLE-BUG-004`는 **`MYCLE-TC-025` (`BVA`)**에서 검출되었습니다.

| ID | 영역 | 도출 경로 | 결함 요약 | Severity / Priority | 증빙 |
| :--- | :--- | :--- | :--- | :---: | :--- |
| **[`MYCLE-BUG-001`](./bug-reports/MYCLE-BUG-001-battery-booking-missing.md)** | 정비 예약 퍼널 | 탐색적 테스트 | 관리 점수 내 '배터리 교체' 예약 진입 시 해당 상품 미노출 | `Medium` / **`High (P1)`** | 텍스트 상세 분석 |
| **[`MYCLE-BUG-002`](./bug-reports/MYCLE-BUG-002-apple-login-race-condition.md)** | 모바일 인증 (iOS) | 탐색적 테스트 | Apple 로그인 + 닫기(`X`) 빠른 연속 입력 시 회원가입 완료 후 UI 미갱신 및 재가입 오류 (레이스 컨디션) | **`High`** / **`High (P1)`** | [GIF](./bug-reports/bug-002-apple-login-race.gif) · [Drive 원본](https://drive.google.com/file/d/1AYWhn_NBl_axQCrBcREZ-wi1GxKQy9mA/view?usp=drivesdk) |
| **[`MYCLE-BUG-003`](./bug-reports/MYCLE-BUG-003-ai-guardrail-bypass.md)** | AI 정비상담 챗봇 | 탐색적 테스트 | `'차량 정비'` 키워드 조합으로 가드레일 우회 및 경쟁사 어플 추천 (`Severity ≠ Priority` 대표 사례) | `Medium` / **`High (P1)`** | [GIF](./bug-reports/bug-003-ai-guardrail-bypass.gif) · [Drive 원본](https://drive.google.com/file/d/12s-Ebim_4c2uxbMjGLVR1lj4w9qQxb7S/view?usp=drivesdk) |
| **[`MYCLE-BUG-004`](./bug-reports/MYCLE-BUG-004-model-length-bva-off-by-one.md)** | 직접 입력 경계값 | `MYCLE-TC-025` (`BVA`) | 차량모델 직접 입력 10자 제한 안내 대비 경계값 **11자 통과**, 12자부터 차단 (`Off-by-one`) | `Low` / `Medium (P2)` | [GIF](./bug-reports/bug-004-model-length-bva.gif) · [Drive 원본](https://drive.google.com/file/d/1UmWPt92uGG931QQB7av3bc9OcWaQGvo2/view?usp=drivesdk) |

---

## 2. 회고: 화이트박스(`Project 1: EES`) vs 블랙박스(`Project 2: 마이클`)

| 비교 항목 | Project 1 (`EES` 웹 — 화이트박스 중심) | Project 2 (`마이클` iOS 앱 — 블랙박스 중심) |
| :--- | :--- | :--- |
| **소스/DB 접근** | 코드·SQL 정적 분석으로 `R-01 ~ R-06` 사전 도출 가능 | 기획서·소스 없이 사용자 시나리오·UI·응답만으로 추론 |
| **핵심 발굴 결함** | RBAC/IDOR 권한 우회, 서버 검증 누락, HTTP 500, 상태 머신 데이터 삭제 | **iOS 네이티브 인증 레이스 컨디션**, **AI 챗봇 가드레일 우회**, **BVA Off-by-one**, 예약 퍼널 이탈 |
| **배운 점** | 코드 구조 이해 시 결함 원인 특정(RCA) 속도 극대화 | 사용자 관점 연속 터치·키워드 조합·전환 퍼널 검증이 실제 서비스 품질을 좌우함 |
