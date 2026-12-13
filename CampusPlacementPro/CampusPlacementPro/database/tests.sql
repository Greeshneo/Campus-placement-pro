-- =====================================================================
-- CampusPlacementPro  |  tests.sql
-- Self-checking SQL tests. Run after schema, sample_data, views,
-- procedures and triggers. Ends with a PASS/FAIL table.
-- All data changes happen inside a transaction that is rolled back,
-- so the database is left exactly as it was.
-- =====================================================================
USE campus_placement_pro;
SET SQL_SAFE_UPDATES = 0;

-- Result table. MEMORY engine = NOT transactional, so ROLLBACK below
-- cannot erase our own test results.
DROP TEMPORARY TABLE IF EXISTS test_results;
CREATE TEMPORARY TABLE test_results (
    test_no    INT AUTO_INCREMENT PRIMARY KEY,
    category   VARCHAR(30)  NOT NULL,
    test_name  VARCHAR(100) NOT NULL,
    status     VARCHAR(4)   NOT NULL,
    details    VARCHAR(200) NULL
) ENGINE = MEMORY;

-- Helper: run a statement that MUST fail; PASS when the database rejects it.
DROP PROCEDURE IF EXISTS sp_test_expect_error;
DELIMITER $$
CREATE PROCEDURE sp_test_expect_error(IN p_category VARCHAR(30),
                                      IN p_name     VARCHAR(100),
                                      IN p_sql      TEXT)
BEGIN
    DECLARE v_failed INT DEFAULT 0;
    DECLARE v_msg    VARCHAR(200) DEFAULT 'no error was raised';
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        SET v_failed = 1;
    END;
    SET @test_sql = p_sql;
    PREPARE stmt FROM @test_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    INSERT INTO test_results (category, test_name, status, details)
    VALUES (p_category, p_name, IF(v_failed = 1, 'PASS', 'FAIL'), LEFT(v_msg, 200));
END$$
DELIMITER ;

-- =====================================================================
-- 1. TABLE CREATION
-- =====================================================================
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Tables', 'All 7 base tables exist', IF(COUNT(*) = 7, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' found')
FROM information_schema.tables
WHERE table_schema = 'campus_placement_pro' AND table_type = 'BASE TABLE'
  AND table_name IN ('departments','students','companies','placement_drives',
                     'applications','interview_rounds','student_audit_log');

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Tables', 'All 4 required views exist', IF(COUNT(*) = 4, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' found')
FROM information_schema.views
WHERE table_schema = 'campus_placement_pro'
  AND table_name IN ('department_placement_summary','company_recruitment_summary',
                     'student_application_status','unplaced_students');

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Tables', 'Sample data volumes meet minimums',
       IF((SELECT COUNT(*) FROM students) >= 15 AND (SELECT COUNT(*) FROM companies) >= 5
          AND (SELECT COUNT(*) FROM placement_drives) >= 5 AND (SELECT COUNT(*) FROM applications) >= 20
          AND (SELECT COUNT(*) FROM interview_rounds) >= 10, 'PASS', 'FAIL'),
       'students>=15, companies>=5, drives>=5, applications>=20, rounds>=10';

-- =====================================================================
-- 2. FOREIGN KEY RELATIONSHIPS
-- =====================================================================
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Foreign keys', 'Five foreign keys are defined', IF(COUNT(*) = 5, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' found')
FROM information_schema.referential_constraints
WHERE constraint_schema = 'campus_placement_pro';

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Foreign keys', 'No orphan applications in sample data',
       IF(COUNT(*) = 0, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' orphans')
FROM applications a
LEFT JOIN students s ON s.student_id = a.student_id
LEFT JOIN placement_drives d ON d.drive_id = a.drive_id
WHERE s.student_id IS NULL OR d.drive_id IS NULL;

START TRANSACTION;

CALL sp_test_expect_error('Foreign keys', 'Student with unknown department is rejected',
  'INSERT INTO students (roll_no,first_name,last_name,email,dept_id,cgpa,graduation_year) VALUES (''T1'',''A'',''B'',''t1@x.edu'',999,7,2026)');
CALL sp_test_expect_error('Foreign keys', 'Application for unknown student is rejected',
  'INSERT INTO applications (student_id, drive_id) VALUES (999, 5)');
CALL sp_test_expect_error('Foreign keys', 'Deleting a company that has drives is blocked (RESTRICT)',
  'DELETE FROM companies WHERE company_id = 1');
CALL sp_test_expect_error('Foreign keys', 'Deleting a department that has students is blocked',
  'DELETE FROM departments WHERE dept_id = 1');

-- =====================================================================
-- 3. DUPLICATE APPLICATION PREVENTION + OTHER CONSTRAINTS
-- =====================================================================
-- Valid first application (student 6, OPEN drive 5), then the SAME pair again.
INSERT INTO applications (student_id, drive_id) VALUES (6, 5);
CALL sp_test_expect_error('Constraints', 'Duplicate application (student 6, drive 5) is rejected',
  'INSERT INTO applications (student_id, drive_id) VALUES (6, 5)');
SET @dup_msg = (SELECT details FROM test_results
                WHERE test_name LIKE 'Duplicate application (student 6%' LIMIT 1);
INSERT INTO test_results (category, test_name, status, details)
VALUES ('Constraints', 'Duplicate was stopped by UNIQUE key uq_application_student_drive',
        IF(@dup_msg LIKE '%uq_application_student_drive%', 'PASS', 'FAIL'), LEFT(@dup_msg, 200));
DELETE FROM applications WHERE student_id = 6 AND drive_id = 5;   -- remove the setup row
CALL sp_test_expect_error('Constraints', 'Duplicate roll number is rejected',
  'INSERT INTO students (roll_no,first_name,last_name,email,dept_id,cgpa,graduation_year) VALUES (''CP2021001'',''A'',''B'',''new1@x.edu'',1,7,2026)');
CALL sp_test_expect_error('Constraints', 'Duplicate email is rejected',
  'INSERT INTO students (roll_no,first_name,last_name,email,dept_id,cgpa,graduation_year) VALUES (''T2'',''A'',''B'',''aarav.krishnan@campus.edu'',1,7,2026)');
CALL sp_test_expect_error('Constraints', 'CGPA above 10 violates CHECK',
  'UPDATE students SET cgpa = 11 WHERE student_id = 1');
CALL sp_test_expect_error('Constraints', 'Negative backlogs violate CHECK',
  'UPDATE students SET backlogs = -1 WHERE student_id = 1');
CALL sp_test_expect_error('Constraints', 'Interview score above 100 violates CHECK',
  'UPDATE interview_rounds SET score = 101 WHERE round_id = 1');
CALL sp_test_expect_error('Constraints', 'NOT NULL: student without last name is rejected',
  'INSERT INTO students (roll_no,first_name,email,dept_id,cgpa,graduation_year) VALUES (''T3'',''A'',''t3@x.edu'',1,7,2026)');
CALL sp_test_expect_error('Triggers', 'Ineligible CGPA blocked by trigger (student 12 -> drive 5)',
  'INSERT INTO applications (student_id, drive_id) VALUES (12, 5)');
CALL sp_test_expect_error('Triggers', 'Application to a COMPLETED drive blocked by trigger',
  'INSERT INTO applications (student_id, drive_id) VALUES (14, 1)');

-- =====================================================================
-- 4. CRUD OPERATIONS (all inside the open transaction)
-- =====================================================================
INSERT INTO students (roll_no, first_name, last_name, email, phone, dept_id, cgpa, backlogs, graduation_year)
VALUES ('CP9999001', 'Test', 'Person', 'test.person@campus.edu', '9000000001', 1, 7.25, 0, 2026);

INSERT INTO test_results (category, test_name, status, details)
SELECT 'CRUD', 'CREATE: inserted student can be read back',
       IF(COUNT(*) = 1, 'PASS', 'FAIL'), 'SELECT by roll_no CP9999001'
FROM students WHERE roll_no = 'CP9999001';

UPDATE students SET cgpa = 8.15 WHERE roll_no = 'CP9999001';
INSERT INTO test_results (category, test_name, status, details)
SELECT 'CRUD', 'UPDATE: CGPA changed to 8.15', IF(cgpa = 8.15, 'PASS', 'FAIL'), CONCAT('cgpa=', cgpa)
FROM students WHERE roll_no = 'CP9999001';

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Triggers', 'Audit rows written for INSERT and UPDATE',
       IF(COUNT(*) = 2, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' audit rows')
FROM student_audit_log
WHERE student_id = (SELECT student_id FROM students WHERE roll_no = 'CP9999001');

SET @test_sid = (SELECT student_id FROM students WHERE roll_no = 'CP9999001');
DELETE FROM students WHERE roll_no = 'CP9999001';
INSERT INTO test_results (category, test_name, status, details)
SELECT 'CRUD', 'DELETE: student removed', IF(COUNT(*) = 0, 'PASS', 'FAIL'), 'SELECT by roll_no CP9999001'
FROM students WHERE roll_no = 'CP9999001';

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Triggers', 'Audit row written for DELETE (history survives)',
       IF(COUNT(*) = 1, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' delete audit row')
FROM student_audit_log WHERE student_id = @test_sid AND action_type = 'DELETE';

-- =====================================================================
-- 5. JOIN RESULTS
-- =====================================================================
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Joins', 'INNER JOIN students-applications returns 20 rows', IF(COUNT(*) = 20, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' rows')
FROM students s INNER JOIN applications a ON a.student_id = s.student_id;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Joins', 'LEFT JOIN finds 3 students with no application', IF(COUNT(*) = 3, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' rows')
FROM students s LEFT JOIN applications a ON a.student_id = s.student_id
WHERE a.application_id IS NULL;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Joins', 'RIGHT JOIN returns 6 companies (1 without a drive)',
       IF(COUNT(*) = 6 AND SUM(d.drive_id IS NULL) = 1, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' rows')
FROM placement_drives d RIGHT JOIN companies c ON c.company_id = d.company_id;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Joins', 'Five-table join returns 20 rows', IF(COUNT(*) = 20, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' rows')
FROM applications a
JOIN students s ON s.student_id = a.student_id
JOIN departments d ON d.dept_id = s.dept_id
JOIN placement_drives pd ON pd.drive_id = a.drive_id
JOIN companies c ON c.company_id = pd.company_id;

-- =====================================================================
-- 6. AGGREGATES
-- =====================================================================
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Aggregates', 'AVG(cgpa) = 7.83', IF(ROUND(AVG(cgpa), 2) = 7.83, 'PASS', 'FAIL'), CONCAT('avg=', ROUND(AVG(cgpa), 4))
FROM students;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Aggregates', 'MIN/MAX cgpa = 6.50 / 9.20',
       IF(MIN(cgpa) = 6.50 AND MAX(cgpa) = 9.20, 'PASS', 'FAIL'), CONCAT(MIN(cgpa), ' / ', MAX(cgpa))
FROM students;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Aggregates', 'SUM(vacancies) = 28 and MAX(package) = 12.00',
       IF(SUM(vacancies) = 28 AND MAX(package_lpa) = 12.00, 'PASS', 'FAIL'),
       CONCAT('vacancies=', SUM(vacancies), ', max=', MAX(package_lpa))
FROM placement_drives;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Aggregates', 'SELECTED applications = 7 (CSE and MECH have 2 each)',
       IF(COUNT(*) = 7, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' selected')
FROM applications WHERE status = 'SELECTED';

-- =====================================================================
-- 7. VIEWS
-- =====================================================================
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Views', 'department_placement_summary: 5 rows, 7 placed, 15 students',
       IF(COUNT(*) = 5 AND SUM(placed_students) = 7 AND SUM(total_students) = 15, 'PASS', 'FAIL'),
       CONCAT(COUNT(*), ' rows, placed=', SUM(placed_students))
FROM department_placement_summary;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Views', 'company_recruitment_summary: 6 rows, 20 applications',
       IF(COUNT(*) = 6 AND SUM(total_applications) = 20, 'PASS', 'FAIL'),
       CONCAT(COUNT(*), ' rows, applications=', SUM(total_applications))
FROM company_recruitment_summary;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Views', 'student_application_status: 20 rows', IF(COUNT(*) = 20, 'PASS', 'FAIL'), CONCAT(COUNT(*), ' rows')
FROM student_application_status;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Views', 'unplaced_students: 8 students, none of them placed',
       IF(COUNT(*) = 8 AND SUM(student_id IN (SELECT student_id FROM applications WHERE status = 'SELECTED')) = 0,
          'PASS', 'FAIL'),
       CONCAT(COUNT(*), ' rows')
FROM unplaced_students;

-- =====================================================================
-- 8. STORED PROCEDURES
-- =====================================================================
CALL sp_add_student('CP9999002', 'Proc', 'Tester', 'proc.tester@campus.edu', '9000000002',
                    'IT', 7.90, 0, 2026, @proc_sid);
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Procedures', 'sp_add_student inserts and returns new id',
       IF(@proc_sid IS NOT NULL AND COUNT(*) = 1, 'PASS', 'FAIL'), CONCAT('new id=', @proc_sid)
FROM students WHERE student_id = @proc_sid;

CALL sp_test_expect_error('Procedures', 'sp_add_student rejects an unknown department code',
  'CALL sp_add_student(''CP9999003'',''Bad'',''Dept'',''bad.dept@campus.edu'',NULL,''XYZ'',7.0,0,2026,@bad_sid)');

CALL sp_apply_to_drive(4, 5, @r1);
INSERT INTO test_results (category, test_name, status, details)
VALUES ('Procedures', 'sp_apply_to_drive accepts an eligible student',
        IF(@r1 LIKE 'SUCCESS%', 'PASS', 'FAIL'), @r1);

CALL sp_apply_to_drive(4, 5, @r2);
INSERT INTO test_results (category, test_name, status, details)
VALUES ('Procedures', 'sp_apply_to_drive blocks a duplicate application',
        IF(@r2 LIKE 'REJECTED%already applied%', 'PASS', 'FAIL'), @r2);

CALL sp_apply_to_drive(12, 5, @r3);
INSERT INTO test_results (category, test_name, status, details)
VALUES ('Procedures', 'sp_apply_to_drive blocks an ineligible student',
        IF(@r3 LIKE 'REJECTED%CGPA%', 'PASS', 'FAIL'), @r3);

-- Undo every change made so far (CRUD, procedures, audit rows).
ROLLBACK;

INSERT INTO test_results (category, test_name, status, details)
SELECT 'Transactions', 'ROLLBACK restored students/applications to sample counts',
       IF((SELECT COUNT(*) FROM students) = 15 AND (SELECT COUNT(*) FROM applications) = 20, 'PASS', 'FAIL'),
       CONCAT((SELECT COUNT(*) FROM students), ' students, ', (SELECT COUNT(*) FROM applications), ' applications');

-- =====================================================================
-- 9. EXPLICIT TRANSACTION ROLLBACK TEST
-- =====================================================================
SET @before_cgpa = (SELECT cgpa FROM students WHERE student_id = 1);
START TRANSACTION;
UPDATE students SET cgpa = 5.00 WHERE student_id = 1;
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Transactions', 'Change is visible inside the open transaction',
       IF(cgpa = 5.00, 'PASS', 'FAIL'), CONCAT('cgpa=', cgpa)
FROM students WHERE student_id = 1;
ROLLBACK;
INSERT INTO test_results (category, test_name, status, details)
SELECT 'Transactions', 'ROLLBACK discards the change',
       IF(cgpa = @before_cgpa, 'PASS', 'FAIL'), CONCAT('cgpa=', cgpa, ' (was ', @before_cgpa, ')')
FROM students WHERE student_id = 1;

-- =====================================================================
-- RESULTS
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_test_expect_error;

SELECT test_no, category, test_name, status, details FROM test_results ORDER BY test_no;

SELECT COUNT(*)                  AS total_tests,
       SUM(status = 'PASS')      AS passed,
       SUM(status = 'FAIL')      AS failed,
       IF(SUM(status = 'FAIL') = 0, 'ALL TESTS PASSED', 'SOME TESTS FAILED') AS verdict
FROM test_results;
