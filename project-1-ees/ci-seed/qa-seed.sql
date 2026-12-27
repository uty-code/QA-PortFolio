/*
 * EES Isolated QA / CI Deterministic Seed Script (EES_LOCAL)
 * -------------------------------------------------------------------------
 * Prerequisite:
 *   1. C:\eval-project\eval\src\main\resources\eval-schema.sql
 *   2. C:\eval-project\eval\src\main\resources\eval-data.sql
 *
 * Purpose:
 *   Provides deterministic IDs matching existing QA suites without touching
 *   any shared/dev database:
 *     - period_id = 24 (CLOSED): historical grade for emp_id 1011 (SCRUM-11 regression)
 *     - period_id = 25 (IN_PROGRESS): active period for E2E / API / k6 load tests
 *     - period_id = 31 (PLANNED): target for EES-PERIOD-002 / 003 API tests
 *     - element_id = 243..248: matches score_243 API request and STAFF/LEADER forms
 *     - mapping_id = 641: manager(1001) SELF mapping (Playwright + Newman)
 *     - mapping_id = 642..646: employees(1011..1015) SELF mappings (k6 load)
 *     - mapping_id = 647: employee(1016) SELF mapping with NO initial rows (R-06 race test)
 *     - mapping_id = 648..649: MANAGER / EXECUTIVE mappings for emp_id 1011
 */

SET NOCOUNT ON;

-- 1. Evaluation periods (evaluation_periods_51)
SET IDENTITY_INSERT evaluation_periods_51 ON;

IF NOT EXISTS (SELECT 1 FROM evaluation_periods_51 WHERE period_id = 24)
INSERT INTO evaluation_periods_51
    (period_id, period_year, period_name, status_code, start_date, end_date, is_deleted, version, created_at, created_by)
VALUES
    (24, 2026, N'2026 상반기 정기 평가', 'CLOSED', '2026-01-01', '2026-06-30', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_periods_51 WHERE period_id = 25)
INSERT INTO evaluation_periods_51
    (period_id, period_year, period_name, status_code, start_date, end_date, is_deleted, version, created_at, created_by)
VALUES
    (25, 2026, N'2026 하반기 정기 평가', 'IN_PROGRESS', '2026-07-01', '2026-12-31', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_periods_51 WHERE period_id = 31)
INSERT INTO evaluation_periods_51
    (period_id, period_year, period_name, status_code, start_date, end_date, is_deleted, version, created_at, created_by)
VALUES
    (31, 2099, N'2099년 QA 테스트 차수', 'PLANNED', '2099-01-01', '2099-12-31', 'n', 0, GETDATE(), 1000);

SET IDENTITY_INSERT evaluation_periods_51 OFF;

-- 2. Company-wide evaluation type weights (dept_id = NULL) for period_id = 25
IF NOT EXISTS (
    SELECT 1 FROM evaluation_type_weights_51
    WHERE period_id = 25 AND dept_id IS NULL AND target_role_code = 'LEADER' AND element_type_code = 'MULTI_DIMENSIONAL'
)
INSERT INTO evaluation_type_weights_51
    (period_id, dept_id, target_role_code, element_type_code, weight, is_deleted, version, created_at, created_by)
VALUES
    (25, NULL, 'LEADER', 'MULTI_DIMENSIONAL', 100.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (
    SELECT 1 FROM evaluation_type_weights_51
    WHERE period_id = 25 AND dept_id IS NULL AND target_role_code = 'STAFF' AND element_type_code = 'PERFORMANCE'
)
INSERT INTO evaluation_type_weights_51
    (period_id, dept_id, target_role_code, element_type_code, weight, is_deleted, version, created_at, created_by)
VALUES
    (25, NULL, 'STAFF', 'PERFORMANCE', 60.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (
    SELECT 1 FROM evaluation_type_weights_51
    WHERE period_id = 25 AND dept_id IS NULL AND target_role_code = 'STAFF' AND element_type_code = 'COMPETENCY'
)
INSERT INTO evaluation_type_weights_51
    (period_id, dept_id, target_role_code, element_type_code, weight, is_deleted, version, created_at, created_by)
VALUES
    (25, NULL, 'STAFF', 'COMPETENCY', 40.00, 'n', 0, GETDATE(), 1000);

-- 3. Company-wide relative grade ratios (dept_id = NULL) for period_id = 25
IF NOT EXISTS (
    SELECT 1 FROM evaluation_grade_ratios_51
    WHERE period_id = 25 AND dept_id IS NULL
)
INSERT INTO evaluation_grade_ratios_51
    (period_id, dept_id, grade_s_ratio, grade_a_ratio, grade_b_ratio, grade_c_ratio, grade_d_ratio, is_deleted, version, created_at, created_by)
VALUES
    (25, NULL, 10, 20, 40, 20, 10, 'n', 0, GETDATE(), 1000);

-- 4. Evaluation elements (evaluation_elements_51) for period_id = 25
-- Note: EvaluationTypeWeightServiceImpl.isWeightSumValid() calls getElementsByPeriodId(periodId, deptId)
-- without falling back to dept_id = NULL, so department-scoped rows are required for each tested team.
DECLARE @dxStrategyDeptId BIGINT = (SELECT dept_id FROM departments_51 WHERE dept_name = N'DX전략팀');
DECLARE @dxServiceDeptId  BIGINT = (SELECT dept_id FROM departments_51 WHERE dept_name = N'DX서비스팀');

SET IDENTITY_INSERT evaluation_elements_51 ON;

-- DX전략팀 (emp_id 1001, 1011~1015): deterministic IDs 243..248 (matches Newman score_243 & k6 load)
IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 243)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (243, 25, @dxStrategyDeptId, 'MULTI_DIMENSIONAL', N'리더십 및 팀 운영', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 244)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (244, 25, @dxStrategyDeptId, 'MULTI_DIMENSIONAL', N'부서 간 협업 및 소통', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 245)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (245, 25, @dxStrategyDeptId, 'PERFORMANCE', N'핵심 KPI 달성도', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 246)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (246, 25, @dxStrategyDeptId, 'PERFORMANCE', N'업무 산출물 품질', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 247)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (247, 25, @dxStrategyDeptId, 'COMPETENCY', N'직무 전문성', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 248)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (248, 25, @dxStrategyDeptId, 'COMPETENCY', N'문제 해결 및 협업', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

-- DX서비스팀 (emp_id 1016): deterministic IDs 253..258 (for R-06 initial insert race test)
IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 253)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (253, 25, @dxServiceDeptId, 'MULTI_DIMENSIONAL', N'리더십 및 팀 운영', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 254)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (254, 25, @dxServiceDeptId, 'MULTI_DIMENSIONAL', N'부서 간 협업 및 소통', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 255)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (255, 25, @dxServiceDeptId, 'PERFORMANCE', N'핵심 KPI 달성도', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 256)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (256, 25, @dxServiceDeptId, 'PERFORMANCE', N'업무 산출물 품질', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 257)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (257, 25, @dxServiceDeptId, 'COMPETENCY', N'직무 전문성', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 258)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (258, 25, @dxServiceDeptId, 'COMPETENCY', N'문제 해결 및 협업', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

-- 전사 공통 기본 설정 (dept_id = NULL)
IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 263)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (263, 25, NULL, 'MULTI_DIMENSIONAL', N'리더십 및 팀 운영', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 264)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (264, 25, NULL, 'MULTI_DIMENSIONAL', N'부서 간 협업 및 소통', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 265)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (265, 25, NULL, 'PERFORMANCE', N'핵심 KPI 달성도', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 266)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (266, 25, NULL, 'PERFORMANCE', N'업무 산출물 품질', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 267)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (267, 25, NULL, 'COMPETENCY', N'직무 전문성', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluation_elements_51 WHERE element_id = 268)
INSERT INTO evaluation_elements_51
    (element_id, period_id, dept_id, element_type_code, element_name, max_score, weight, is_deleted, version, created_at, created_by)
VALUES
    (268, 25, NULL, 'COMPETENCY', N'문제 해결 및 협업', 100.00, 50.00, 'n', 0, GETDATE(), 1000);

SET IDENTITY_INSERT evaluation_elements_51 OFF;

-- 5. Evaluator mappings (evaluator_mappings_51) for period_id = 25
SET IDENTITY_INSERT evaluator_mappings_51 ON;

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 641)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (641, 25, 1001, 1001, 'SELF', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 642)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (642, 25, 1011, 1011, 'SELF', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 643)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (643, 25, 1012, 1012, 'SELF', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 644)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (644, 25, 1013, 1013, 'SELF', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 645)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (645, 25, 1014, 1014, 'SELF', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 646)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (646, 25, 1015, 1015, 'SELF', 'n', 0, GETDATE(), 1000);

-- Intentionally left without initial evaluations_51 rows for R-06 initial insert race test
IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 647)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (647, 25, 1016, 1016, 'SELF', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 648)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (648, 25, 1011, 1001, 'MANAGER', 'n', 0, GETDATE(), 1000);

IF NOT EXISTS (SELECT 1 FROM evaluator_mappings_51 WHERE mapping_id = 649)
INSERT INTO evaluator_mappings_51
    (mapping_id, period_id, evaluatee_id, evaluator_id, relation_type_code, is_deleted, version, created_at, created_by)
VALUES
    (649, 25, 1011, 1041, 'EXECUTIVE', 'n', 0, GETDATE(), 1000);

SET IDENTITY_INSERT evaluator_mappings_51 OFF;

-- 6. Initial submitted evaluations (evaluations_51)
-- mapping_id = 641 (LEADER 1001: MULTI_DIMENSIONAL elements 243, 244)
IF NOT EXISTS (SELECT 1 FROM evaluations_51 WHERE mapping_id = 641 AND element_id = 243 AND is_deleted = 'n')
INSERT INTO evaluations_51
    (mapping_id, element_id, score, reason, confirm_status_code, is_deleted, version, created_at, created_by)
VALUES
    (641, 243, 85, N'초기 시드 평가', 'SUBMITTED', 'n', 0, GETDATE(), 1001);

IF NOT EXISTS (SELECT 1 FROM evaluations_51 WHERE mapping_id = 641 AND element_id = 244 AND is_deleted = 'n')
INSERT INTO evaluations_51
    (mapping_id, element_id, score, reason, confirm_status_code, is_deleted, version, created_at, created_by)
VALUES
    (641, 244, 85, N'초기 시드 평가', 'SUBMITTED', 'n', 0, GETDATE(), 1001);

-- mapping_id = 642..646 (STAFF 1011..1015: PERFORMANCE 245..246, COMPETENCY 247..248)
DECLARE @m TABLE (mapping_id BIGINT, emp_id BIGINT);
INSERT INTO @m (mapping_id, emp_id) VALUES
    (642, 1011),
    (643, 1012),
    (644, 1013),
    (645, 1014),
    (646, 1015);

INSERT INTO evaluations_51
    (mapping_id, element_id, score, reason, confirm_status_code, is_deleted, version, created_at, created_by)
SELECT m.mapping_id, el.element_id, 80, N'초기 시드 평가', 'SUBMITTED', 'n', 0, GETDATE(), m.emp_id
FROM @m m
CROSS JOIN (VALUES (245), (246), (247), (248)) AS el(element_id)
WHERE NOT EXISTS (
    SELECT 1 FROM evaluations_51 e
    WHERE e.mapping_id = m.mapping_id AND e.element_id = el.element_id AND e.is_deleted = 'n'
);

-- 7. Historical final grade (final_grades_51) for SCRUM-11 / BUG-007 regression
IF NOT EXISTS (
    SELECT 1 FROM final_grades_51
    WHERE period_id = 24 AND emp_id = 1011 AND is_deleted = 'n'
)
INSERT INTO final_grades_51
    (period_id, emp_id, total_score, final_grade_code, is_deleted, version, created_at, created_by)
VALUES
    (24, 1011, 88, 'A', 'n', 0, GETDATE(), 1000);

PRINT 'QA seed completed successfully.';
GO
