-- =====================================================================
-- CampusPlacementPro  |  triggers.sql
-- Audit trail for students + eligibility enforcement for applications.
-- Load LAST (after sample_data.sql) so the bulk sample load is not audited.
-- =====================================================================
USE campus_placement_pro;

DROP TRIGGER IF EXISTS trg_students_after_insert;
DROP TRIGGER IF EXISTS trg_students_after_update;
DROP TRIGGER IF EXISTS trg_students_after_delete;
DROP TRIGGER IF EXISTS trg_applications_before_insert;

DELIMITER $$

-- ---------------------------------------------------------------------
-- Audit: new student
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_students_after_insert
AFTER INSERT ON students
FOR EACH ROW
BEGIN
    INSERT INTO student_audit_log (student_id, action_type, old_cgpa, new_cgpa, details, changed_by)
    VALUES (NEW.student_id, 'INSERT', NULL, NEW.cgpa,
            CONCAT('Student ', NEW.roll_no, ' created'), USER());
END$$

-- ---------------------------------------------------------------------
-- Audit: CGPA / backlog changes (other column edits are not logged)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_students_after_update
AFTER UPDATE ON students
FOR EACH ROW
BEGIN
    IF NOT (OLD.cgpa <=> NEW.cgpa) OR NOT (OLD.backlogs <=> NEW.backlogs) THEN
        INSERT INTO student_audit_log (student_id, action_type, old_cgpa, new_cgpa, details, changed_by)
        VALUES (NEW.student_id, 'UPDATE', OLD.cgpa, NEW.cgpa,
                CONCAT('CGPA ', OLD.cgpa, ' -> ', NEW.cgpa,
                       '; backlogs ', OLD.backlogs, ' -> ', NEW.backlogs),
                USER());
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Audit: deleted student (the log has no FK so the history is kept)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_students_after_delete
AFTER DELETE ON students
FOR EACH ROW
BEGIN
    INSERT INTO student_audit_log (student_id, action_type, old_cgpa, new_cgpa, details, changed_by)
    VALUES (OLD.student_id, 'DELETE', OLD.cgpa, NULL,
            CONCAT('Student ', OLD.roll_no, ' deleted'), USER());
END$$

-- ---------------------------------------------------------------------
-- Eligibility guard: the database itself refuses an application when the
-- drive is not OPEN or the student misses the CGPA / backlog criteria.
-- (Duplicates are stopped by UNIQUE uq_application_student_drive.)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_applications_before_insert
BEFORE INSERT ON applications
FOR EACH ROW
BEGIN
    DECLARE v_cgpa     DECIMAL(4,2);
    DECLARE v_backlogs INT;
    DECLARE v_min_cgpa DECIMAL(4,2);
    DECLARE v_max_back INT;
    DECLARE v_status   VARCHAR(20);

    SELECT cgpa, backlogs INTO v_cgpa, v_backlogs
    FROM students WHERE student_id = NEW.student_id;

    SELECT min_cgpa, max_backlogs, status INTO v_min_cgpa, v_max_back, v_status
    FROM placement_drives WHERE drive_id = NEW.drive_id;

    IF v_status IS NOT NULL AND v_status <> 'OPEN' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Application rejected: drive is not OPEN';
    END IF;
    IF v_cgpa IS NOT NULL AND v_min_cgpa IS NOT NULL AND v_cgpa < v_min_cgpa THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Application rejected: CGPA below drive minimum';
    END IF;
    IF v_backlogs IS NOT NULL AND v_max_back IS NOT NULL AND v_backlogs > v_max_back THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Application rejected: too many backlogs for this drive';
    END IF;
END$$

DELIMITER ;

SHOW TRIGGERS FROM campus_placement_pro;
