# EES Performance & Concurrency Testing (k6)

`eval-project`는 **평가 마감일 직전에 제출 요청이 집중되는 B2B 사원 평가 시스템**입니다.  
이미 설치된 `k6 v2.0.0`으로 동시 제출 경합(낙관적 락 충돌 제어)과 응답 시간(p95)을 검증합니다.

## 계획 중인 시나리오
1. **Smoke Load:** 소수 VU(예: 5명)로 주요 조회·로그인 API 정상 응답 확인
2. **Concurrent Submit (경합 제어):** 동일 평가서(`version` 동일)를 다수 VU가 동시에 제출/수정 요청 → Lost Update 미발생 및 500 에러 0건(예상된 충돌 안내/리다이렉트) 검증
3. **Peak Simulation:** 마감 직전 부하(예: 50~100 VU)에서 p95 응답 시간, 에러율, DB 병목 관찰

## 실행 예시 (추후 `scripts/concurrent-submit.js` 작성 후)
```powershell
k6 version
k6 run scripts/concurrent-submit.js
```

## 기록할 지표
- Throughput (RPS / 총 요청 수)
- Latency (`avg`, `p95`, `p99`)
- HTTP 에러율 및 낙관적 락 충돌 처리 성공률
- 테스트 중 발견된 병목 및 개선 제안
