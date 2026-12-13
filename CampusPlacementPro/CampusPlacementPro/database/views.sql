-- =====================================================================
-- CampusPlacementPro  |  views.sql
-- Four required analytics views. Load after sample_data.sql.
-- =====================================================================
USE campus_placement_pro;

-- ---------------------------------------------------------------------
-- 1. department_placement_summary
--    One row per department: headcount, placed, unplaced, % placed,
--    average CGPA and package statistics for placed students.
--    The derived table "placed" holds ONE row per placed student, so
--    joining it never inflates the student count or the CGPA average.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW department_placement_summary AS
SELECT d.dept_id,
       d.dept_code,
       d.dept_name,
       COUNT(s.student_id)                                         AS total_students,
       COUNT(p.student_id)                                         AS placed_students,
       COUNT(s.student_id) - COUNT(p.student_id)                   AS unplaced_students,
       ROUND(100 * COUNT(p.student_id) / NULLIF(COUNT(s.student_id), 0), 2)
                                                                   AS placement_percentage,
       ROUND(AVG(s.cgpa), 2)                                       AS avg_cgpa,
       MAX(p.best_package)                                         AS highest_package_lpa,
       ROUND(AVG(p.best_package), 2)                               AS avg_package_lpa
FROM departments d
LEFT JOIN students s ON s.dept_id = d.dept_id
LEFT JOIN (SELECT a.student_id,
                  MAX(pd.package_lpa) AS best_package
           FROM applications a
           JOIN placement_drives pd ON pd.drive_id = a.drive_id
           WHERE a.status = 'SELECTED'
           GROUP BY a.student_id) p ON p.student_id = s.student_id
GROUP BY d.dept_id, d.dept_code, d.dept_name;

-- ---------------------------------------------------------------------
-- 2. company_recruitment_summary
--    One row per company (including companies with no drives).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW company_recruitment_summary AS
SELECT c.company_id,
       c.company_name,
       c.industry,
       COUNT(DISTINCT pd.drive_id)                          AS drives_conducted,
       COUNT(a.application_id)                              AS total_applications,
       COALESCE(SUM(a.status = 'SELECTED'), 0)              AS students_selected,
       ROUND(100 * COALESCE(SUM(a.status = 'SELECTED'), 0)
                 / NULLIF(COUNT(a.application_id), 0), 2)   AS selection_rate_pct,
       MAX(pd.package_lpa)                                  AS highest_package_lpa
FROM companies c
LEFT JOIN placement_drives pd ON pd.company_id = c.company_id
LEFT JOIN applications a      ON a.drive_id    = pd.drive_id
GROUP BY c.company_id, c.company_name, c.industry;

-- ---------------------------------------------------------------------
-- 3. student_application_status
--    One row per application with student, company, drive and an
--    interview-progress summary (rounds attempted / passed).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW student_application_status AS
SELECT s.student_id,
       s.roll_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       d.dept_code,
       s.cgpa,
       a.application_id,
       c.company_name,
       pd.job_title,
       pd.package_lpa,
       a.status                               AS application_status,
       a.applied_at,
       COALESCE(r.rounds_attempted, 0)        AS rounds_attempted,
       COALESCE(r.rounds_passed, 0)           AS rounds_passed
FROM applications a
JOIN students s          ON s.student_id = a.student_id
JOIN departments d       ON d.dept_id    = s.dept_id
JOIN placement_drives pd ON pd.drive_id  = a.drive_id
JOIN companies c         ON c.company_id = pd.company_id
LEFT JOIN (SELECT application_id,
                  COUNT(*)                        AS rounds_attempted,
                  SUM(result = 'PASSED')          AS rounds_passed
           FROM interview_rounds
           GROUP BY application_id) r ON r.application_id = a.application_id;

-- ---------------------------------------------------------------------
-- 4. unplaced_students
--    Students with NO 'SELECTED' application, with their current state.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW unplaced_students AS
SELECT s.student_id,
       s.roll_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       d.dept_code,
       s.cgpa,
       s.backlogs,
       COUNT(a.application_id)                AS applications_made,
       CASE
           WHEN COUNT(a.application_id) = 0                          THEN 'Not Applied'
           WHEN SUM(a.status IN ('APPLIED', 'SHORTLISTED')) > 0      THEN 'In Process'
           ELSE 'Not Placed'
       END                                    AS current_status
FROM students s
JOIN departments d        ON d.dept_id    = s.dept_id
LEFT JOIN applications a  ON a.student_id = s.student_id
WHERE NOT EXISTS (SELECT 1
                  FROM applications x
                  WHERE x.student_id = s.student_id
                    AND x.status = 'SELECTED')
GROUP BY s.student_id, s.roll_no, s.first_name, s.last_name,
         d.dept_code, s.cgpa, s.backlogs;

-- Preview
SELECT * FROM department_placement_summary ORDER BY placement_percentage DESC;
