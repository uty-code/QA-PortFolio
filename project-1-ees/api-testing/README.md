# EES API Testing (Postman + Newman)

`eval-project`의 핵심 API를 UI와 분리해 검증하고, 정상(Positive) 케이스뿐 아니라 **예외(Negative) 및 권한(401/403/404/409)** 응답을 자동 검증(Assertion)합니다.

## 파일 배치 규칙
- `postman/ees-api-collection.json` : Postman에서 Export한 Collection v2.1 JSON
- `postman/ees-local.environment.example.json` : 환경변수 예시 파일 (실제 비밀번호/토큰 포함 금지)

## 실행 방법 (Newman CLI — Node.js `npx` 활용)
별도 전역 설치 없이 `npx newman`으로 실행할 수 있습니다.

```powershell
cd c:\qa\project-1-ees\api-testing

# 기본 실행
npx newman run postman/ees-api-collection.json -e postman/ees-local.environment.json

# CLI + HTML 리포트 출력 (추후 newman-reporter-htmlextra 설치 시)
npx newman run postman/ees-api-collection.json -e postman/ees-local.environment.json -r cli,json --reporter-json-export reports/newman-result.json
```

## 포함 예정 테스트 시나리오
1. **인증:** 로그인 성공 / 비밀번호 오류 / 미인증 요청 차단(401)
2. **권한(RBAC):** `EMPLOYEE` → 관리자 API 호출 차단(403), 타인 평가 ID 접근 차단
3. **상태 전이 / 유효성:** 필수값 누락, 점수 범위 초과, 마감(`CLOSED`) 차수 수정 차단
4. **동시성:** 구버전 `version`으로 중복 제출/수정 요청 시 충돌 처리 검증
