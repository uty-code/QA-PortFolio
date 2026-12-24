/*
 * EES (Employee Evaluation System) MSSQL 데이터 정합성 검증 쿼리 (실전 실행판)
 * ------------------------------------------------------------------------
 * 테이블/컬럼명은 C:\eval-project\ERD.sql 및 MyBatis Mapper XML 기준 검증 완료.
 * TableAccessGuardInterceptor 정책에 따라 모든 테이블은 _51 접미사를 사용합니다.
 * 기대 결과: 1~6번 쿼리 모두 0건(이상 데이터 없음), 7번은 분포 요약 확인용.
 */

-- 1. [평가 차수] 허용되지 않은 상태 코드 점검 (기대 결과: 0건)
-- 허용 상태(4단계): PLANNED, IN_PROGRESS, COMPLETED, CLOSED
SELECT period_id, period_year, period_name, status_code
FROM evaluation_periods_51
WHERE is_deleted = 'n'
  AND (
      status_code IS NULL
      OR status_code NOT IN ('PLANNED', 'IN_PROGRESS', 'COMPLETED', 'CLOSED')
  );

-- 2. [평가 차수] IN_PROGRESS 상태 차수 2건 이상 중복 존재 점검 (기대 결과: 0건)
SELECT status_code, COUNT(*) AS in_progress_cnt
FROM evaluation_periods_51
WHERE is_deleted = 'n'
  AND status_code = 'IN_PROGRESS'
GROUP BY status_code
HAVING COUNT(*) > 1;

-- 3. [다면 평가 매핑] 동일 차수/피평가자/평가자/관계유형 중복 매핑 점검 (기대 결과: 0건)
SELECT period_id, evaluatee_id, evaluator_id, relation_type_code, COUNT(*) AS dup_cnt
FROM evaluator_mappings_51
WHERE is_deleted = 'n'
GROUP BY period_id, evaluatee_id, evaluator_id, relation_type_code
HAVING COUNT(*) > 1;

-- 4. [다면 평가 매핑] SELF가 아닌데 평가자 == 피평가자인 이상 매핑 점검 (기대 결과: 0건)
SELECT mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code
FROM evaluator_mappings_51
WHERE is_deleted = 'n'
  AND relation_type_code <> 'SELF'
  AND evaluator_id = evaluatee_id;

-- 5. [평가 제출 / R-06 동시성] 동일 (mapping_id, element_id) 중복 제출 행 점검 (기대 결과: 0건)
-- 최초 Insert 경합(더블클릭/동시 요청) 시 UNIQUE 제약 부재로 중복 적재되는 결함 탐지용
SELECT mapping_id, element_id, COUNT(*) AS dup_eval_cnt
FROM evaluations_51
WHERE is_deleted = 'n'
GROUP BY mapping_id, element_id
HAVING COUNT(*) > 1;

-- 6. [평가 제출 / R-05 입력 검증] 비정상 점수 범위 또는 음수 version 점검 (기대 결과: 0건)
SELECT eval_id, mapping_id, element_id, score, confirm_status_code, version
FROM evaluations_51
WHERE is_deleted = 'n'
  AND (score IS NULL OR score < 0 OR score > 100 OR version IS NULL OR version < 0);

-- 7. [최종 등급] 이상 점수·비허용 등급 점검 및 부서별 등급 분포 요약
-- 7-1) 이상치 점검 (기대 결과: 0건)
SELECT grade_id, period_id, emp_id, total_score, final_grade_code, version
FROM final_grades_51
WHERE is_deleted = 'n'
  AND (
      total_score IS NULL
      OR total_score < 0
      OR total_score > 100
      OR final_grade_code IS NULL
      OR final_grade_code NOT IN ('S', 'A', 'B', 'C', 'D', '-')
      OR version IS NULL
      OR version < 0
  );

-- 7-2) 차수·부서별 최종 등급 분포 확인 (LRM TO 합계 / 동점자 초과 배분 검증용)
SELECT fg.period_id,
       e.dept_id,
       fg.final_grade_code,
       COUNT(*) AS grade_cnt
FROM final_grades_51 fg
JOIN employees_51 e ON fg.emp_id = e.emp_id
WHERE fg.is_deleted = 'n'
  AND e.is_deleted = 'n'
GROUP BY fg.period_id, e.dept_id, fg.final_grade_code
ORDER BY fg.period_id DESC, e.dept_id, fg.final_grade_code;
