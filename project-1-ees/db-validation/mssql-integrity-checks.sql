/*
 * EES (Employee Evaluation System) MSSQL 데이터 정합성 검증 쿼리 템플릿
 * ----------------------------------------------------------------------
 * 사용법: eval-project의 ERD.sql 실제 테이블/컬럼명에 맞게 식별자를 조정한 뒤 실행합니다.
 * 목적: UI/API 테스트 결과와 실제 DB 상태가 100% 일치하는지 교차 검증 (기대 이상 건수 = 0건)
 */

-- 1. [평가 차수] 허용되지 않은 상태 코드 존재 여부 점검
-- 기대 결과: 0건 (PLANNED, IN_PROGRESS, CLOSED 외 값 없음)
/*
SELECT period_id, status
FROM evaluation_period
WHERE status NOT IN ('PLANNED', 'IN_PROGRESS', 'CLOSED');
*/

-- 2. [다면 평가 매핑] 동일 차수/평가자/피평가자 중복 매핑 점검
-- 기대 결과: 0건
/*
SELECT period_id, evaluator_id, evaluatee_id, eval_type, COUNT(*) AS dup_cnt
FROM evaluator_mapping
GROUP BY period_id, evaluator_id, evaluatee_id, eval_type
HAVING COUNT(*) > 1;
*/

-- 3. [다면 평가 매핑] 자기 평가(SELF)가 아닌데 평가자 == 피평가자인 데이터 점검
-- 기대 결과: 0건
/*
SELECT mapping_id, period_id, evaluator_id, evaluatee_id, eval_type
FROM evaluator_mapping
WHERE eval_type <> 'SELF'
  AND evaluator_id = evaluatee_id;
*/

-- 4. [상대평가 등급] 부서별 LRM 등급 TO 합계 == 평가 대상 총 인원 일치 여부 점검
-- 기대 결과: 0건 (불일치 부서 없음)
/*
SELECT dept_id,
       SUM(grade_to_count) AS total_to,
       MAX(target_emp_count) AS target_cnt
FROM final_grade_allocation
GROUP BY dept_id
HAVING SUM(grade_to_count) <> MAX(target_emp_count);
*/

-- 5. [동시 제출 / 낙관적 락] 제출 완료(SUBMITTED) 이후 version 음수/NULL 점검
-- 기대 결과: 0건
/*
SELECT result_id, status, version
FROM evaluation_result
WHERE version IS NULL OR version < 0;
*/
