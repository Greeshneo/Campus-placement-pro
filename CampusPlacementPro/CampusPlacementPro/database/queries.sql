-- =====================================================================
-- CampusPlacementPro  |  queries.sql
-- 24 commented queries. Run AFTER schema, sample_data, views,
-- procedures and triggers. Execute one block at a time with
-- Ctrl+Enter (current statement) or the whole file with Ctrl+Shift+Enter.
-- The file is re-runnable: every data change is undone/cleaned up.
-- =====================================================================
USE campus_placement_pro;
SET SQL_SAFE_UPDATES = 0;   -- Workbench "safe update" mode blocks some WHERE clauses

-- #####################################################################
-- BASIC SQL
-- #####################################################################

-- ---------------------------------------------------------------------
-- Q1. INSERT student records (multi-row insert; dept_id 1 = CSE, 2 = IT)
-- ---------------------------------------------------------------------
INSERT INTO students
    (roll_no, first_name, last_name, email, phone, dept_id, cgpa, backlogs, graduation_year)
VALUES
    ('CP2021016', 'Tarun',  'Mohan', 'tarun.mohan@campus.edu',  '9876500016', 1, 7.85, 0, 2026),
    ('CP2021017', 'Nithya', 'Raman', 'nithya.raman@campus.edu', '9876500017', 2, 8.35, 0, 2026);

-- ---------------------------------------------------------------------
-- Q2. SELECT all students (with department name via JOIN) -> 17 rows
-- ---------------------------------------------------------------------
SELECT s.student_id, s.roll_no, s.first_name, s.last_name, d.dept_code, s.cgpa, s.backlogs
FROM students s
JOIN departments d ON d.dept_id = s.dept_id
ORDER BY s.student_id;

-- ---------------------------------------------------------------------
-- Q3. UPDATE student CGPA (fires the audit trigger; see Q24)
-- ---------------------------------------------------------------------
UPDATE students SET cgpa = 8.05 WHERE roll_no = 'CP2021016';

SELECT roll_no, first_name, cgpa FROM students WHERE roll_no = 'CP2021016';   -- 8.05

-- ---------------------------------------------------------------------
-- Q4. DELETE student records (removes the two rows inserted in Q1)
-- ---------------------------------------------------------------------
DELETE FROM students WHERE roll_no IN ('CP2021016', 'CP2021017');

SELECT COUNT(*) AS students_after_delete FROM students;                        -- 15

-- ---------------------------------------------------------------------
-- Q5. Search students with LIKE (name starts with 'S' OR email contains 'raj')
-- ---------------------------------------------------------------------
SELECT roll_no, first_name, last_name, email
FROM students
WHERE first_name LIKE 'S%'
   OR email LIKE '%raj%';

-- ---------------------------------------------------------------------
-- Q6. WHERE + ORDER BY: CSE/IT students with CGPA >= 8 and no backlogs,
--     best CGPA first
-- ---------------------------------------------------------------------
SELECT s.roll_no, CONCAT(s.first_name, ' ', s.last_name) AS student_name, d.dept_code, s.cgpa
FROM students s
JOIN departments d ON d.dept_id = s.dept_id
WHERE d.dept_code IN ('CSE', 'IT')
  AND s.cgpa >= 8.0
  AND s.backlogs = 0
ORDER BY s.cgpa DESC, s.last_name ASC;

-- #####################################################################
-- INTERMEDIATE SQL
-- #####################################################################

-- ---------------------------------------------------------------------
-- Q7. INNER JOIN students + applications (only students WITH applications)
-- ---------------------------------------------------------------------
SELECT s.roll_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       a.application_id, a.drive_id, a.status, a.applied_at
FROM students s
INNER JOIN applications a ON a.student_id = s.student_id
ORDER BY s.roll_no, a.application_id;                                          -- 20 rows

-- ---------------------------------------------------------------------
-- Q8. LEFT JOIN: students who have NOT applied anywhere (IS NULL trick)
-- ---------------------------------------------------------------------
SELECT s.roll_no, CONCAT(s.first_name, ' ', s.last_name) AS student_name, s.cgpa
FROM students s
LEFT JOIN applications a ON a.student_id = s.student_id
WHERE a.application_id IS NULL
ORDER BY s.roll_no;                                                            -- 3 rows (9, 14, 15)

-- ---------------------------------------------------------------------
-- Q9. RIGHT JOIN: every company, with its drives if any
--     (Zephyr Cloud Labs has no drive -> NULLs in the drive columns)
-- ---------------------------------------------------------------------
SELECT c.company_name, d.job_title, d.package_lpa, d.status
FROM placement_drives d
RIGHT JOIN companies c ON c.company_id = d.company_id
ORDER BY c.company_name;                                                       -- 6 rows

-- ---------------------------------------------------------------------
-- Q10. GROUP BY department: headcount and placed students
-- ---------------------------------------------------------------------
SELECT d.dept_code,
       COUNT(DISTINCT s.student_id) AS total_students,
       COUNT(DISTINCT CASE WHEN a.status = 'SELECTED' THEN s.student_id END) AS placed_students
FROM departments d
LEFT JOIN students s     ON s.dept_id    = d.dept_id
LEFT JOIN applications a ON a.student_id = s.student_id
GROUP BY d.dept_id, d.dept_code
ORDER BY placed_students DESC, d.dept_code;

-- ---------------------------------------------------------------------
-- Q11. HAVING: departments with at least 2 selections (offers)
-- ---------------------------------------------------------------------
SELECT d.dept_code, COUNT(*) AS selections
FROM applications a
JOIN students s    ON s.student_id = a.student_id
JOIN departments d ON d.dept_id    = s.dept_id
WHERE a.status = 'SELECTED'
GROUP BY d.dept_id, d.dept_code
HAVING COUNT(*) >= 2;                                                          -- CSE, MECH

-- ---------------------------------------------------------------------
-- Q12. COUNT, SUM, AVG, MIN, MAX
-- ---------------------------------------------------------------------
SELECT COUNT(*)              AS total_students,
       ROUND(AVG(cgpa), 2)   AS avg_cgpa,
       MIN(cgpa)             AS min_cgpa,
       MAX(cgpa)             AS max_cgpa,
       SUM(backlogs)         AS total_backlogs
FROM students;

SELECT COUNT(*)                   AS total_drives,
       SUM(vacancies)             AS total_vacancies,
       ROUND(AVG(package_lpa), 2) AS avg_package_lpa,
       MIN(package_lpa)           AS min_package_lpa,
       MAX(package_lpa)           AS max_package_lpa
FROM placement_drives;

-- ---------------------------------------------------------------------
-- Q13. DISTINCT: departments that actually have students, and graduation years
-- ---------------------------------------------------------------------
SELECT DISTINCT d.dept_name
FROM students s
JOIN departments d ON d.dept_id = s.dept_id
ORDER BY d.dept_name;

SELECT DISTINCT graduation_year FROM students;

-- ---------------------------------------------------------------------
-- Q14. BETWEEN: students with CGPA in the 7.5 - 8.5 band (inclusive)
-- ---------------------------------------------------------------------
SELECT roll_no, first_name, last_name, cgpa
FROM students
WHERE cgpa BETWEEN 7.50 AND 8.50
ORDER BY cgpa DESC;

-- #####################################################################
-- ADVANCED SQL
-- #####################################################################

-- ---------------------------------------------------------------------
-- Q15. Subquery: students whose CGPA is above the overall average (7 rows)
-- ---------------------------------------------------------------------
SELECT roll_no, first_name, last_name, cgpa
FROM students
WHERE cgpa > (SELECT AVG(cgpa) FROM students)
ORDER BY cgpa DESC;

-- ---------------------------------------------------------------------
-- Q16. Correlated subquery: topper of each department
--      (the inner query is re-evaluated per outer row using s.dept_id)
-- ---------------------------------------------------------------------
SELECT d.dept_code, s.roll_no, s.first_name, s.cgpa
FROM students s
JOIN departments d ON d.dept_id = s.dept_id
WHERE s.cgpa = (SELECT MAX(s2.cgpa)
                FROM students s2
                WHERE s2.dept_id = s.dept_id)
ORDER BY d.dept_code;                                                          -- 5 rows

-- ---------------------------------------------------------------------
-- Q17. CASE: placement status and CGPA band per student
-- ---------------------------------------------------------------------
SELECT s.roll_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       CASE
           WHEN COALESCE(SUM(a.status = 'SELECTED'), 0) > 0          THEN 'Placed'
           WHEN COUNT(a.application_id) = 0                          THEN 'Not Applied'
           WHEN SUM(a.status IN ('APPLIED', 'SHORTLISTED')) > 0      THEN 'In Process'
           ELSE 'Not Placed'
       END AS placement_status,
       CASE
           WHEN s.cgpa >= 9.0 THEN 'Distinction'
           WHEN s.cgpa >= 8.0 THEN 'First Class+'
           WHEN s.cgpa >= 7.0 THEN 'First Class'
           ELSE 'Second Class'
       END AS cgpa_band
FROM students s
LEFT JOIN applications a ON a.student_id = s.student_id
GROUP BY s.student_id, s.roll_no, s.first_name, s.last_name, s.cgpa
ORDER BY placement_status, s.roll_no;     -- Placed 7, In Process 1, Not Placed 4, Not Applied 3

-- ---------------------------------------------------------------------
-- Q18. CTEs: department placement percentage built from two named steps
-- ---------------------------------------------------------------------
WITH dept_stats AS (
    SELECT dept_id, COUNT(*) AS total_students, ROUND(AVG(cgpa), 2) AS avg_cgpa
    FROM students
    GROUP BY dept_id
),
placed AS (
    SELECT s.dept_id, COUNT(DISTINCT s.student_id) AS placed_students
    FROM students s
    JOIN applications a ON a.student_id = s.student_id
    WHERE a.status = 'SELECTED'
    GROUP BY s.dept_id
)
SELECT d.dept_name,
       ds.total_students,
       ds.avg_cgpa,
       COALESCE(p.placed_students, 0) AS placed_students,
       ROUND(100 * COALESCE(p.placed_students, 0) / ds.total_students, 2) AS placement_pct
FROM departments d
JOIN dept_stats ds ON ds.dept_id = d.dept_id
LEFT JOIN placed p ON p.dept_id  = d.dept_id
ORDER BY placement_pct DESC, d.dept_name;

-- ---------------------------------------------------------------------
-- Q19. Window functions
--  (a) ROW_NUMBER: CGPA ranking inside each department (restarts per dept)
--  (b) RANK: technical-round scores; the two 82s tie, so the next rank is 5
-- ---------------------------------------------------------------------
SELECT d.dept_code, s.roll_no, s.cgpa,
       ROW_NUMBER() OVER (PARTITION BY s.dept_id ORDER BY s.cgpa DESC) AS rank_in_dept
FROM students s
JOIN departments d ON d.dept_id = s.dept_id
ORDER BY d.dept_code, rank_in_dept;

SELECT s.roll_no, ir.score,
       RANK()       OVER (ORDER BY ir.score DESC) AS score_rank,
       ROW_NUMBER() OVER (ORDER BY ir.score DESC) AS row_num
FROM interview_rounds ir
JOIN applications a ON a.application_id = ir.application_id
JOIN students s     ON s.student_id     = a.student_id
WHERE ir.round_type = 'TECHNICAL' AND ir.score IS NOT NULL
ORDER BY score_rank, s.roll_no;

-- ---------------------------------------------------------------------
-- Q20. Multi-table JOIN: complete placement report
--      students + departments + applications + drives + companies
--      + interview summary (derived table)
-- ---------------------------------------------------------------------
SELECT s.roll_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       d.dept_code,
       s.cgpa,
       c.company_name,
       pd.job_title,
       pd.package_lpa,
       a.status                          AS application_status,
       COALESCE(r.rounds_attempted, 0)   AS rounds_attempted,
       r.avg_score
FROM applications a
JOIN students s          ON s.student_id = a.student_id
JOIN departments d       ON d.dept_id    = s.dept_id
JOIN placement_drives pd ON pd.drive_id  = a.drive_id
JOIN companies c         ON c.company_id = pd.company_id
LEFT JOIN (SELECT application_id,
                  COUNT(*)            AS rounds_attempted,
                  ROUND(AVG(score),2) AS avg_score
           FROM interview_rounds
           GROUP BY application_id) r ON r.application_id = a.application_id
ORDER BY c.company_name, a.status, s.roll_no;                                  -- 20 rows

-- ---------------------------------------------------------------------
-- Q21. Transactions: START TRANSACTION / COMMIT / ROLLBACK
-- ---------------------------------------------------------------------
-- (a) ROLLBACK: the change is visible inside the transaction only.
START TRANSACTION;
UPDATE applications SET status = 'SELECTED' WHERE application_id = 17;
SELECT application_id, status AS status_inside_transaction FROM applications WHERE application_id = 17;  -- SELECTED
ROLLBACK;
SELECT application_id, status AS status_after_rollback FROM applications WHERE application_id = 17;      -- REJECTED

-- (b) COMMIT with a SAVEPOINT: two statements succeed or fail together.
START TRANSACTION;
UPDATE students SET cgpa = cgpa + 0.10 WHERE roll_no = 'CP2021008';
SAVEPOINT after_cgpa_update;
UPDATE students SET cgpa = 5.00 WHERE roll_no = 'CP2021009';  -- a mistaken second change...
ROLLBACK TO SAVEPOINT after_cgpa_update;                       -- ...undone; the first update is kept
COMMIT;
SELECT roll_no, cgpa AS cgpa_after_commit FROM students WHERE roll_no = 'CP2021008';                     -- 7.90

-- restore original value (its own committed transaction)
START TRANSACTION;
UPDATE students SET cgpa = cgpa - 0.10 WHERE roll_no = 'CP2021008';
COMMIT;

-- ---------------------------------------------------------------------
-- Q22. Views (definitions are in views.sql)
-- ---------------------------------------------------------------------
SELECT * FROM department_placement_summary ORDER BY placement_percentage DESC;
SELECT * FROM company_recruitment_summary  ORDER BY students_selected DESC;
SELECT * FROM student_application_status   WHERE application_status = 'SELECTED';
SELECT * FROM unplaced_students            ORDER BY current_status, cgpa DESC;

-- ---------------------------------------------------------------------
-- Q23. Stored procedures (definitions are in procedures.sql)
-- ---------------------------------------------------------------------
CALL sp_add_student('CP2021099', 'Demo', 'Student', 'demo.student@campus.edu',
                    '9876500099', 'CSE', 7.70, 0, 2026, @new_student_id);
SELECT @new_student_id AS new_student_id;

-- Apply: student 4 (CGPA 8.4) to OPEN drive 5 -> SUCCESS
CALL sp_apply_to_drive(4, 5, @msg);   SELECT @msg AS result_success;
-- Same student again -> duplicate prevented
CALL sp_apply_to_drive(4, 5, @msg);   SELECT @msg AS result_duplicate;
-- Student 12 (CGPA 6.5) -> below drive minimum
CALL sp_apply_to_drive(12, 5, @msg);  SELECT @msg AS result_ineligible;
-- Completed drive -> not open
CALL sp_apply_to_drive(14, 1, @msg);  SELECT @msg AS result_closed;

CALL sp_department_report('CSE');

-- clean up the demo rows (application first is automatic through ON DELETE CASCADE)
DELETE FROM students     WHERE roll_no = 'CP2021099';
DELETE FROM applications WHERE student_id = 4 AND drive_id = 5;

-- ---------------------------------------------------------------------
-- Q24. Triggers: audit trail (definitions are in triggers.sql)
--      Every CGPA change below is logged automatically.
-- ---------------------------------------------------------------------
UPDATE students SET cgpa = 7.95 WHERE roll_no = 'CP2021008';
UPDATE students SET cgpa = 7.80 WHERE roll_no = 'CP2021008';   -- restore original

SELECT audit_id, student_id, action_type, old_cgpa, new_cgpa, details, changed_by, changed_at
FROM student_audit_log
ORDER BY audit_id DESC
LIMIT 10;

-- The eligibility trigger blocks bad data even for plain INSERTs.
-- Uncomment to see ERROR 1644 'Application rejected: CGPA below drive minimum':
-- INSERT INTO applications (student_id, drive_id) VALUES (12, 5);
