# QA Portfolio Workspace Rules

이 파일은 `c:\qa` 워크스페이스에서 모든 대화마다 자동 적용되는 상시 지침입니다.

## 1. Jira 버그 티켓 작성 표준 양식 (`QA Testing` / `SCRUM`)

사용자에게 Jira 등록용 복붙 문구를 제공하거나 Jira 이슈를 생성할 때는 반드시 아래 기존 표준(`SCRUM-5 ~ SCRUM-9`)을 따른다.

- **프로젝트:** `QA Testing` (`SCRUM`)
- **이슈 유형:** `버그`
- **스프린트:** `SCRUM Sprint 0`
- **요약(제목):** `[모듈명] 핵심 결함 내용 (원인/유형 요약)`
  - **`[BUG-XXX]` 접두사를 붙이지 않는다.**
  - 예: `[평가 차수] 팀장(ROLE_MANAGER) 계정으로 관리자 전용 차수 생성·삭제 가능 (인가 우회)`
- **우선 순위:** `Highest` / `High` / `Medium` / `Low` (`docs/qa-standards.md` 기준)
- **레이블:** PascalCase 결함 유형(`RBAC`, `IDOR`, `Security`, `Validation`, `State-Bug`, `Server-500`, `Regression`, `Playwright-E2E` 등) + `Severity-<Critical|High|Medium|Low>` + `<연관 TC_ID>`
- **설명 (Markdown 6개 섹션 고정 — `■` 기호나 `[사전 조건]` 대괄호 형식 금지):**

```markdown
### 1. 사전 조건 (Pre-conditions)
- 환경: ...
- 계정: ...
- 대상: ...

### 2. 재현 절차 (Steps to Reproduce)
1. ...
2. ...

### 3. 기대 결과 (Expected Result)
- ...

### 4. 실제 결과 (Actual Result)
- ...

### 5. 1차 원인 추정 (Root Cause)
- `파일명`(L라인): 핵심 원인 설명
- 권장 조치: 수정 방향 요약

### 6. 증빙 자료
- 첨부 파일 목록(GIF / MP4 / PNG) 및 자동화·테스트 데이터 원복 메모
```

## 2. QA 포트폴리오 작업 공통 규칙

- **CSV 인코딩 유지:** `project-1-ees/manual-qa/test-cases/ees-test-cases.csv` 편집 시 항상 **`UTF-8 BOM`(`utf-8-sig`)** 인코딩을 유지한다.
- **Git 커밋 및 보안:** 커밋 메시지에 이모지를 사용하지 않으며, 실제 DB IP/계정/비밀번호, 테스트 계정 비밀번호, `.env`, `ees-local.environment.json` 등 민감 정보를 커밋하지 않는다.
- **Notion 업데이트 안전성:** 기존 이미지·GIF·하위 페이지 링크 삭제를 방지하기 위해 `replace_content` 대신 반드시 **`update_content`**로 타겟 구간만 수정한다.
