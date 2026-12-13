-- =====================================================================
-- CampusPlacementPro  |  schema.sql
-- Creates the database and all tables (MySQL 8.0+).
-- Run order: schema -> sample_data -> views -> procedures -> triggers
--            -> queries (and tests.sql any time after that)
-- =====================================================================

-- Re-runnable: wipes any previous copy of the project database.
DROP DATABASE IF EXISTS campus_placement_pro;
CREATE DATABASE campus_placement_pro
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE campus_placement_pro;

-- ---------------------------------------------------------------------
-- 1. departments  (lookup table; removes repeated department text from
--    students -> 3NF)
-- ---------------------------------------------------------------------
CREATE TABLE departments (
    dept_id     INT          NOT NULL AUTO_INCREMENT,
    dept_code   VARCHAR(10)  NOT NULL,
    dept_name   VARCHAR(100) NOT NULL,
    hod_name    VARCHAR(100) NULL,
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_departments      PRIMARY KEY (dept_id),
    CONSTRAINT uq_departments_code UNIQUE (dept_code),
    CONSTRAINT uq_departments_name UNIQUE (dept_name)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 2. students
-- ---------------------------------------------------------------------
CREATE TABLE students (
    student_id       INT           NOT NULL AUTO_INCREMENT,
    roll_no          VARCHAR(20)   NOT NULL,
    first_name       VARCHAR(50)   NOT NULL,
    last_name        VARCHAR(50)   NOT NULL,
    email            VARCHAR(120)  NOT NULL,
    phone            VARCHAR(15)   NULL,
    dept_id          INT           NOT NULL,
    cgpa             DECIMAL(4,2)  NOT NULL DEFAULT 0.00,
    backlogs         INT           NOT NULL DEFAULT 0,
    graduation_year  SMALLINT      NOT NULL,
    created_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_students        PRIMARY KEY (student_id),
    CONSTRAINT uq_students_roll   UNIQUE (roll_no),
    CONSTRAINT uq_students_email  UNIQUE (email),
    CONSTRAINT fk_students_dept   FOREIGN KEY (dept_id)
        REFERENCES departments (dept_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_students_cgpa     CHECK (cgpa BETWEEN 0 AND 10),
    CONSTRAINT chk_students_backlogs CHECK (backlogs >= 0),
    CONSTRAINT chk_students_year     CHECK (graduation_year BETWEEN 2000 AND 2100),
    CONSTRAINT chk_students_email    CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT chk_students_phone    CHECK (phone IS NULL OR phone REGEXP '^[0-9]{10}$')
) ENGINE = InnoDB;

CREATE INDEX idx_students_dept ON students (dept_id);
CREATE INDEX idx_students_cgpa ON students (cgpa);
CREATE INDEX idx_students_name ON students (last_name, first_name);

-- ---------------------------------------------------------------------
-- 3. companies
-- ---------------------------------------------------------------------
CREATE TABLE companies (
    company_id     INT          NOT NULL AUTO_INCREMENT,
    company_name   VARCHAR(100) NOT NULL,
    industry       VARCHAR(60)  NOT NULL,
    hq_city        VARCHAR(60)  NOT NULL,
    website        VARCHAR(150) NULL,
    contact_email  VARCHAR(120) NOT NULL,
    created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_companies       PRIMARY KEY (company_id),
    CONSTRAINT uq_companies_name  UNIQUE (company_name),
    CONSTRAINT uq_companies_email UNIQUE (contact_email),
    CONSTRAINT chk_companies_email CHECK (contact_email LIKE '%_@_%._%')
) ENGINE = InnoDB;

CREATE INDEX idx_companies_industry ON companies (industry);

-- ---------------------------------------------------------------------
-- 4. placement_drives  (one company can run many drives)
-- ---------------------------------------------------------------------
CREATE TABLE placement_drives (
    drive_id               INT          NOT NULL AUTO_INCREMENT,
    company_id             INT          NOT NULL,
    job_title              VARCHAR(100) NOT NULL,
    package_lpa            DECIMAL(5,2) NOT NULL,
    min_cgpa               DECIMAL(4,2) NOT NULL DEFAULT 6.00,
    max_backlogs           INT          NOT NULL DEFAULT 0,
    vacancies              INT          NOT NULL DEFAULT 1,
    registration_deadline  DATE         NOT NULL,
    drive_date             DATE         NOT NULL,
    status                 ENUM('UPCOMING','OPEN','CLOSED','COMPLETED')
                           NOT NULL DEFAULT 'UPCOMING',
    created_at             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_drives         PRIMARY KEY (drive_id),
    CONSTRAINT fk_drives_company FOREIGN KEY (company_id)
        REFERENCES companies (company_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_drives_package   CHECK (package_lpa > 0),
    CONSTRAINT chk_drives_mincgpa   CHECK (min_cgpa BETWEEN 0 AND 10),
    CONSTRAINT chk_drives_backlogs  CHECK (max_backlogs >= 0),
    CONSTRAINT chk_drives_vacancies CHECK (vacancies > 0),
    CONSTRAINT chk_drives_dates     CHECK (registration_deadline <= drive_date)
) ENGINE = InnoDB;

CREATE INDEX idx_drives_company ON placement_drives (company_id);
CREATE INDEX idx_drives_status  ON placement_drives (status, drive_date);

-- ---------------------------------------------------------------------
-- 5. applications  (student <-> drive, many-to-many resolved)
--    UNIQUE (student_id, drive_id) prevents duplicate applications.
-- ---------------------------------------------------------------------
CREATE TABLE applications (
    application_id  INT      NOT NULL AUTO_INCREMENT,
    student_id      INT      NOT NULL,
    drive_id        INT      NOT NULL,
    status          ENUM('APPLIED','SHORTLISTED','SELECTED','REJECTED','WITHDRAWN')
                    NOT NULL DEFAULT 'APPLIED',
    applied_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                             ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_applications PRIMARY KEY (application_id),
    CONSTRAINT uq_application_student_drive UNIQUE (student_id, drive_id),
    CONSTRAINT fk_applications_student FOREIGN KEY (student_id)
        REFERENCES students (student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_applications_drive FOREIGN KEY (drive_id)
        REFERENCES placement_drives (drive_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE INDEX idx_applications_drive  ON applications (drive_id);
CREATE INDEX idx_applications_status ON applications (status);

-- ---------------------------------------------------------------------
-- 6. interview_rounds  (an application can have several rounds)
-- ---------------------------------------------------------------------
CREATE TABLE interview_rounds (
    round_id        INT          NOT NULL AUTO_INCREMENT,
    application_id  INT          NOT NULL,
    round_number    TINYINT      NOT NULL,
    round_type      ENUM('APTITUDE','TECHNICAL','GROUP_DISCUSSION','HR') NOT NULL,
    scheduled_at    DATETIME     NOT NULL,
    result          ENUM('PENDING','PASSED','FAILED') NOT NULL DEFAULT 'PENDING',
    score           DECIMAL(5,2) NULL,
    interviewer     VARCHAR(100) NULL,
    remarks         VARCHAR(255) NULL,
    CONSTRAINT pk_rounds PRIMARY KEY (round_id),
    CONSTRAINT uq_round_per_application UNIQUE (application_id, round_number),
    CONSTRAINT fk_rounds_application FOREIGN KEY (application_id)
        REFERENCES applications (application_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_rounds_number CHECK (round_number BETWEEN 1 AND 6),
    CONSTRAINT chk_rounds_score  CHECK (score IS NULL OR score BETWEEN 0 AND 100),
    CONSTRAINT chk_rounds_result_score CHECK (result = 'PENDING' OR score IS NOT NULL)
) ENGINE = InnoDB;

CREATE INDEX idx_rounds_type_result ON interview_rounds (round_type, result);

-- ---------------------------------------------------------------------
-- 7. student_audit_log  (filled by triggers; deliberately has NO foreign
--    key so history survives when a student row is deleted)
-- ---------------------------------------------------------------------
CREATE TABLE student_audit_log (
    audit_id     INT          NOT NULL AUTO_INCREMENT,
    student_id   INT          NOT NULL,
    action_type  ENUM('INSERT','UPDATE','DELETE') NOT NULL,
    old_cgpa     DECIMAL(4,2) NULL,
    new_cgpa     DECIMAL(4,2) NULL,
    details      VARCHAR(255) NULL,
    changed_by   VARCHAR(100) NOT NULL,
    changed_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_audit PRIMARY KEY (audit_id)
) ENGINE = InnoDB;

CREATE INDEX idx_audit_student ON student_audit_log (student_id, changed_at);

-- Quick confirmation
SHOW TABLES;
