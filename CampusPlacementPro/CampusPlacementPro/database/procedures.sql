-- =====================================================================
-- CampusPlacementPro  |  procedures.sql
-- Stored procedures used by the SQL demos and by JDBC CallableStatement.
-- NOTE: none of these procedures issue COMMIT / START TRANSACTION, so the
-- caller (Workbench script or JDBC) stays in control of the transaction.
-- =====================================================================
USE campus_placement_pro;

DROP PROCEDURE IF EXISTS sp_add_student;
DROP PROCEDURE IF EXISTS sp_apply_to_drive;
DROP PROCEDURE IF EXISTS sp_department_report;

DELIMITER $$

-- ---------------------------------------------------------------------
-- sp_add_student: resolves dept_code -> dept_id, validates, inserts and
-- returns the new student_id through an OUT parameter.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_add_student(
    IN  p_roll_no          VARCHAR(20),
    IN  p_first_name       VARCHAR(50),
    IN  p_last_name        VARCHAR(50),
    IN  p_email            VARCHAR(120),
    IN  p_phone            VARCHAR(15),
    IN  p_dept_code        VARCHAR(10),
    IN  p_cgpa             DECIMAL(4,2),
    IN  p_backlogs         INT,
    IN  p_graduation_year  SMALLINT,
    OUT p_student_id       INT
)
BEGIN
    DECLARE v_dept_id INT DEFAULT NULL;

    SELECT dept_id INTO v_dept_id
    FROM departments
    WHERE dept_code = p_dept_code;

    IF v_dept_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'sp_add_student: unknown department code';
    END IF;

    INSERT INTO students
        (roll_no, first_name, last_name, email, phone,
         dept_id, cgpa, backlogs, graduation_year)
    VALUES
        (p_roll_no, p_first_name, p_last_name, p_email, p_phone,
         v_dept_id, p_cgpa, p_backlogs, p_graduation_year);

    SET p_student_id = LAST_INSERT_ID();
END$$

-- ---------------------------------------------------------------------
-- sp_apply_to_drive: business-rule checked application.
-- p_result starts with 'SUCCESS', 'REJECTED' or 'ERROR' so callers can
-- branch on it without catching exceptions.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_apply_to_drive(
    IN  p_student_id INT,
    IN  p_drive_id   INT,
    OUT p_result     VARCHAR(150)
)
proc: BEGIN
    DECLARE v_cgpa       DECIMAL(4,2);
    DECLARE v_backlogs   INT;
    DECLARE v_min_cgpa   DECIMAL(4,2);
    DECLARE v_max_back   INT;
    DECLARE v_status     VARCHAR(20);

    DECLARE EXIT HANDLER FOR 1062          -- duplicate key (uq_application_student_drive)
        SET p_result = 'REJECTED: student has already applied to this drive';
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        SET p_result = 'ERROR: application could not be saved';

    SELECT cgpa, backlogs INTO v_cgpa, v_backlogs
    FROM students WHERE student_id = p_student_id;

    SELECT min_cgpa, max_backlogs, status
      INTO v_min_cgpa, v_max_back, v_status
    FROM placement_drives WHERE drive_id = p_drive_id;

    IF v_cgpa IS NULL THEN
        SET p_result = 'ERROR: student not found';
        LEAVE proc;
    END IF;
    IF v_status IS NULL THEN
        SET p_result = 'ERROR: drive not found';
        LEAVE proc;
    END IF;
    IF v_status <> 'OPEN' THEN
        SET p_result = CONCAT('REJECTED: drive is ', v_status, ', not OPEN');
        LEAVE proc;
    END IF;
    IF v_cgpa < v_min_cgpa THEN
        SET p_result = CONCAT('REJECTED: CGPA ', v_cgpa, ' is below required ', v_min_cgpa);
        LEAVE proc;
    END IF;
    IF v_backlogs > v_max_back THEN
        SET p_result = CONCAT('REJECTED: ', v_backlogs, ' backlogs exceed allowed ', v_max_back);
        LEAVE proc;
    END IF;

    INSERT INTO applications (student_id, drive_id) VALUES (p_student_id, p_drive_id);
    SET p_result = CONCAT('SUCCESS: application #', LAST_INSERT_ID(), ' created');
END$$

-- ---------------------------------------------------------------------
-- sp_department_report: returns one result set for a department.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_department_report(IN p_dept_code VARCHAR(10))
BEGIN
    SELECT s.roll_no,
           CONCAT(s.first_name, ' ', s.last_name)                AS student_name,
           s.cgpa,
           COUNT(a.application_id)                               AS applications_made,
           COALESCE(SUM(a.status = 'SELECTED'), 0)               AS offers_received,
           MAX(CASE WHEN a.status = 'SELECTED' THEN pd.package_lpa END)
                                                                 AS best_package_lpa,
           CASE
               WHEN COALESCE(SUM(a.status = 'SELECTED'), 0) > 0  THEN 'Placed'
               WHEN COUNT(a.application_id) = 0                  THEN 'Not Applied'
               WHEN SUM(a.status IN ('APPLIED','SHORTLISTED')) > 0 THEN 'In Process'
               ELSE 'Not Placed'
           END                                                   AS placement_status
    FROM students s
    JOIN departments d            ON d.dept_id   = s.dept_id
    LEFT JOIN applications a      ON a.student_id = s.student_id
    LEFT JOIN placement_drives pd ON pd.drive_id = a.drive_id
    WHERE d.dept_code = p_dept_code
    GROUP BY s.student_id, s.roll_no, s.first_name, s.last_name, s.cgpa
    ORDER BY s.cgpa DESC;
END$$

DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'campus_placement_pro';
