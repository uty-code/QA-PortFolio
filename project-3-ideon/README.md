# Project 3 — IDEON 팀 협업 AI 기획 챗봇 품질 평가 및 회귀 검증

> **Notion 상세 페이지:** [[Project 3] IDEON — 팀 협업 AI 기획 챗봇 품질 평가 및 회귀 검증](https://overjoyed-manager-d6d.notion.site/Project-3-IDEON-AI-440072048a6581ae9261fd92adaaac45)  
> **원본 평가 저장소:** https://github.com/sku-NLP-project/evaluation

**`frontend` / `backend` / `evaluation` 3개 레포 팀 협업 프로젝트**에서 AI 기반 서비스 기획 고도화 챗봇(**IDEON**)의 **품질 검증을 전담**하며, 과적합을 막는 데이터셋 3중 분리와 PR 단위 Holdout A/B 회귀 평가를 수행한 기록입니다.

---

## 1. 프로젝트 개요

| 항목 | 내용 |
| :--- | :--- |
| **대상 서비스** | IDEON — AI 기반 서비스 기획 고도화 챗봇 |
| **협업 구성** | `frontend` / `backend` / `evaluation` 3개 레포 팀 프로젝트 (**품질 검증 전담**) |
| **검증 기간** | 2026.12.04 ~ 2026.12.12 |
| **원본 저장소** | https://github.com/sku-NLP-project/evaluation |
| **핵심 결과** | `PR #15` 미공개 Holdout 3종 A/B 검증 — 이슈 탐지 Micro F1 **`53.3% → 86.7% (+33.4%p)`**, 정상 기획서 Critic 오탐 **`5건 → 2건 (-60.0%)`** |

---

## 2. 평가 설계 (과적합 방지 & 공정 비교)

- **데이터셋 3중 분리:**
  - `scenarios/dev/` (**3종**): 모델 비교 및 프롬프트 튜닝 전용
  - `scenarios/eval/` (**8종**, 단일 턴 5 + 다중 턴 3): 본실험 최종 평가용 (튜닝 단계와 분리)
  - `scenarios/holdout/` (**3종**): 기존 `dev`/`eval`과 도메인이 겹치지 않는 신규 미공개 시나리오로 PR 수정 효과 일반화 검증
- **공정 비교 통제:**
  - 전 버전 동일 모델·생성 파라미터 고정, `Structured Outputs`(JSON 스키마) 통일 적용
  - 시나리오당 **3회 반복** 실행 후 평균(Mean)·표준편차(SD) 기록
  - `seed=42` 난수로 모델·버전 식별자를 마스킹한 뒤 **블라인드 선채점** 후 복호화해 확증 편향 방지
- **비용 · 안정성 관리:**
  - 목표 예산 **$5.00** 이내 관리 — 6개 라운드(`162 runs / 480 LLM calls`, **$1.4931**) + Holdout 검증(`18 runs / 78 LLM calls`, **$0.0553**)
  - API 장애 및 JSON/Pydantic 스키마 파싱 실패 **0건**

---

## 3. 팀 협업 & PR 기반 회귀 검증 성과

- **모델 선정 (12/05 ~ 12/06):** 4개 모델 비교(`Hydrogen`, `Luna`, `Terra`, `mini`) 및 `V1` 천장 효과 보조 검증을 통해, 비용·속도·변별력 균형이 가장 좋은 **`gpt-6-luna`** 확정
- **PR별 회귀 검증 피드백:** 백엔드/프롬프트 팀원의 수정 PR(`PR #2`, `PR #14`, `PR #15`)마다 평가 파이프라인을 돌려 정탐/오탐 수치와 오류 태그 리포트 공유
- **평가 파이프라인 자체 결함 수정 (`4cbcd17`):** 평가 집계 로직 버그를 직접 발견·수정하고 모델 선정 블라인드 채점 편향 보정

### `PR #15` (`8367266`) 미공개 Holdout 3종 A/B 검증 결과 (`r3 → r4`)

| 영역 | 핵심 지표 | 수정 전 (`r3: 42676be`) | 수정 후 (`r4: 8367266`) | 변화 |
| :--- | :--- | :---: | :---: | :---: |
| **Track A (단일 턴 2종)** | 이슈 탐지 Micro **F1** (`P / R`) | `53.3%` (`53.3% / 53.3%`) | **`86.7%`** (`86.7% / 86.7%`) | **`+33.4%p`** |
| **Track A (단일 턴 2종)** | 이슈 TP / FP / GT | `8 / 7 / 15` | **`13 / 2 / 15`** | TP +5, FP -5 |
| **Track A (단일 턴 2종)** | 누락 탐지 Micro **F1** (`TP/GT`) | `87.5%` (`21/27`) | **`94.1%`** (`24/27`) | **`+6.6%p`** |
| **Track B (`holdout_03`)** | 정상 완결 기획서 Critic 오탐(FP) | `5건` (`0-FP: 0/3`) | **`2건`** (`0-FP: 1/3`) | **`-60.0%`** |
| **Track B (`holdout_03`)** | 문맥 유지율 / 비환각률 | `100% (12/12)` / `100% (0/30)` | `100% (12/12)` / `100% (0/30)` | 유지 |

---

## 4. 원본 보고서 & 비교 차트 (`sku-NLP-project/evaluation`)

- **종합 보고서 (12/05~12/11):** [ideon_evaluation_comprehensive_report_1211.md](https://github.com/sku-NLP-project/evaluation/blob/main/results/reports/ideon_evaluation_comprehensive_report_1211.md)
- **PR #15 Holdout 검증 보고서 (12/12):** [holdout_r4_validation_report_1212.md](https://github.com/sku-NLP-project/evaluation/blob/main/results/reports/holdout_r4_validation_report_1212.md)
- **비교 차트:**
  - [holdout_r3_vs_r4_comparison.png](https://github.com/sku-NLP-project/evaluation/blob/main/results/reports/charts/holdout_r3_vs_r4_comparison.png)
  - [track_a_v1_v4_metrics.png](https://github.com/sku-NLP-project/evaluation/blob/main/results/reports/charts/track_a_v1_v4_metrics.png)
  - [track_b_v3_v4_metrics.png](https://github.com/sku-NLP-project/evaluation/blob/main/results/reports/charts/track_b_v3_v4_metrics.png)
