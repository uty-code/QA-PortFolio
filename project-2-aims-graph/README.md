# Project 2 — AIMS-Graph (Second-Brain) 비동기 · AI(LLM) 품질 검증

> **대상 저장소:** https://github.com/uty-code/Second-Brain  
> **Notion 상세 페이지:** [[Project 2] AIMS-Graph](https://app.notion.com/p/Project-2-AIMS-Graph-AI-LLM-43d072048a658174a0f4e2e764277585)

기존 개발 테스트를 **QA 엔지니어 관점의 리스크 방어·품질 게이트(Quality Gate) 사례**로 재구성하는 차별화 프로젝트입니다.

## 정리 예정 항목
1. **아키텍처 & 품질 리스크 매핑:** `Outbox → Kafka → Neo4j` 비동기 일관성 및 중복/누락 리스크
2. **인증/API 보안 검증 재정리:** `JwtInterceptorBlacklistTest`, `JwtInterceptorTest` 등
3. **LLM 출력 품질 평가(Eval) 기준 & 지표:** `HallucinationInspector`, `MergeQualityInspector`
4. **CI 품질 게이트:** `.github/workflows/test-automation.yml` 실행 흐름 및 머지 차단 기준
5. **트러블슈팅 & 회고:** 비결정적 LLM 출력 테스트 분리 전략
