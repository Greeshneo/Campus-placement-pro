-- =====================================================================
-- CampusPlacementPro  |  sample_data.sql
-- All records are fictional. Load AFTER schema.sql.
-- Counts: 5 departments, 15 students, 6 companies, 5 drives,
--         20 applications, 14 interview rounds, 3 audit rows.
-- =====================================================================
USE campus_placement_pro;

-- ---------------------------------------------------------------------
INSERT INTO departments (dept_id, dept_code, dept_name, hod_name) VALUES
(1, 'CSE',  'Computer Science and Engineering',        'Dr. R. Natarajan'),
(2, 'IT',   'Information Technology',                  'Dr. S. Meenakshi'),
(3, 'ECE',  'Electronics and Communication Engineering','Dr. K. Vijayalakshmi'),
(4, 'MECH', 'Mechanical Engineering',                  'Dr. P. Arumugam'),
(5, 'EEE',  'Electrical and Electronics Engineering',  'Dr. T. Saravanan');

-- ---------------------------------------------------------------------
INSERT INTO students
(student_id, roll_no, first_name, last_name, email, phone, dept_id, cgpa, backlogs, graduation_year) VALUES
( 1, 'CP2021001', 'Aarav',    'Krishnan',    'aarav.krishnan@campus.edu',    '9876500001', 1, 8.90, 0, 2026),
( 2, 'CP2021002', 'Meera',    'Subramanian', 'meera.subramanian@campus.edu', '9876500002', 1, 9.20, 0, 2026),
( 3, 'CP2021003', 'Karthik',  'Raja',        'karthik.raja@campus.edu',      '9876500003', 1, 7.60, 0, 2026),
( 4, 'CP2021004', 'Divya',    'Lakshmi',     'divya.lakshmi@campus.edu',     '9876500004', 2, 8.40, 0, 2026),
( 5, 'CP2021005', 'Naveen',   'Kumar',       'naveen.kumar@campus.edu',      '9876500005', 2, 7.10, 0, 2026),
( 6, 'CP2021006', 'Priya',    'Ramesh',      'priya.ramesh@campus.edu',      '9876500006', 2, 9.00, 0, 2026),
( 7, 'CP2021007', 'Arjun',    'Selvam',      'arjun.selvam@campus.edu',      '9876500007', 3, 8.10, 0, 2026),
( 8, 'CP2021008', 'Sneha',    'Iyer',        'sneha.iyer@campus.edu',        '9876500008', 3, 7.80, 0, 2026),
( 9, 'CP2021009', 'Vikram',   'Anand',       'vikram.anand@campus.edu',      '9876500009', 3, 6.90, 1, 2026),
(10, 'CP2021010', 'Harini',   'Balaji',      'harini.balaji@campus.edu',     '9876500010', 4, 8.00, 0, 2026),
(11, 'CP2021011', 'Surya',    'Prakash',     'surya.prakash@campus.edu',     '9876500011', 4, 7.20, 0, 2026),
(12, 'CP2021012', 'Lavanya',  'Murugan',     'lavanya.murugan@campus.edu',   '9876500012', 4, 6.50, 2, 2026),
(13, 'CP2021013', 'Rohit',    'Venkat',      'rohit.venkat@campus.edu',      '9876500013', 5, 8.60, 0, 2026),
(14, 'CP2021014', 'Ishwarya', 'Devi',        'ishwarya.devi@campus.edu',     '9876500014', 5, 7.40, 0, 2026),
(15, 'CP2021015', 'Manoj',    'Pandian',     'manoj.pandian@campus.edu',     '9876500015', 5, 6.80, 1, 2026);

-- ---------------------------------------------------------------------
-- Company 6 (Zephyr Cloud Labs) intentionally has NO drive yet:
-- it makes the RIGHT JOIN example (query 9) meaningful.
INSERT INTO companies (company_id, company_name, industry, hq_city, website, contact_email) VALUES
(1, 'TechNova Solutions',   'IT Services',      'Bengaluru',  'https://www.technova.example',   'hr@technova.example'),
(2, 'Infracore Systems',    'Software Product', 'Chennai',    'https://www.infracore.example',  'campus@infracore.example'),
(3, 'VoltEdge Electronics', 'Electronics',      'Hyderabad',  'https://www.voltedge.example',   'talent@voltedge.example'),
(4, 'Mechtron Industries',  'Manufacturing',    'Coimbatore', 'https://www.mechtron.example',   'careers@mechtron.example'),
(5, 'FinSphere Analytics',  'FinTech',          'Mumbai',     'https://www.finsphere.example',  'hiring@finsphere.example'),
(6, 'Zephyr Cloud Labs',    'Cloud Computing',  'Pune',       'https://www.zephyrcloud.example','jobs@zephyrcloud.example');

-- ---------------------------------------------------------------------
INSERT INTO placement_drives
(drive_id, company_id, job_title, package_lpa, min_cgpa, max_backlogs, vacancies,
 registration_deadline, drive_date, status) VALUES
(1, 1, 'Software Engineer',          6.50, 7.00, 0, 10, '2025-08-05', '2025-08-10', 'COMPLETED'),
(2, 2, 'Backend Developer',         12.00, 8.00, 0,  5, '2025-08-20', '2025-08-25', 'COMPLETED'),
(3, 3, 'Embedded Systems Engineer',  7.50, 7.00, 1,  4, '2025-09-08', '2025-09-12', 'COMPLETED'),
(4, 4, 'Graduate Engineer Trainee',  5.20, 6.50, 2,  6, '2025-09-20', '2025-09-26', 'COMPLETED'),
(5, 5, 'Data Analyst',               9.50, 7.50, 0,  3, '2025-12-31', '2026-01-20', 'OPEN');

-- ---------------------------------------------------------------------
-- 20 applications. Every row satisfies the drive's eligibility rules.
INSERT INTO applications (application_id, student_id, drive_id, status, applied_at) VALUES
( 1,  1, 1, 'SELECTED',    '2025-08-01 10:15:00'),
( 2,  2, 1, 'REJECTED',    '2025-08-01 11:00:00'),
( 3,  3, 1, 'REJECTED',    '2025-08-02 09:30:00'),
( 4,  4, 1, 'REJECTED',    '2025-08-02 14:20:00'),
( 5,  5, 1, 'REJECTED',    '2025-08-03 16:45:00'),
( 6,  2, 2, 'SELECTED',    '2025-08-15 10:05:00'),
( 7,  1, 2, 'REJECTED',    '2025-08-15 12:10:00'),
( 8,  6, 2, 'SELECTED',    '2025-08-16 09:50:00'),
( 9,  4, 2, 'REJECTED',    '2025-08-16 15:25:00'),
(10, 13, 2, 'REJECTED',    '2025-08-17 11:35:00'),
(11,  7, 3, 'SELECTED',    '2025-09-01 10:00:00'),
(12,  8, 3, 'REJECTED',    '2025-09-01 13:40:00'),
(13, 13, 3, 'SELECTED',    '2025-09-02 09:15:00'),
(14,  3, 3, 'REJECTED',    '2025-09-02 17:05:00'),
(15, 10, 4, 'SELECTED',    '2025-09-15 10:30:00'),
(16, 11, 4, 'SELECTED',    '2025-09-15 11:45:00'),
(17, 12, 4, 'REJECTED',    '2025-09-16 09:20:00'),
(18,  5, 4, 'WITHDRAWN',   '2025-09-16 14:10:00'),
(19,  3, 5, 'APPLIED',     '2025-12-05 10:00:00'),
(20,  1, 5, 'SHORTLISTED', '2025-12-05 10:30:00');

-- ---------------------------------------------------------------------
-- 14 interview rounds. Technical scores 82 appear twice on purpose
-- so RANK() vs ROW_NUMBER() differ in query 19.
INSERT INTO interview_rounds
(round_id, application_id, round_number, round_type, scheduled_at, result, score, interviewer, remarks) VALUES
( 1,  1, 1, 'TECHNICAL',        '2025-08-10 10:00:00', 'PASSED', 82.00, 'Anitha Rao',   'Strong in data structures'),
( 2,  1, 2, 'HR',               '2025-08-10 14:00:00', 'PASSED', 88.00, 'Mohan Das',    'Good communication'),
( 3,  2, 1, 'TECHNICAL',        '2025-08-10 10:45:00', 'FAILED', 45.00, 'Anitha Rao',   'Weak problem solving'),
( 4,  6, 1, 'TECHNICAL',        '2025-08-25 10:00:00', 'PASSED', 91.00, 'Vikas Nair',   'Excellent system design'),
( 5,  6, 2, 'HR',               '2025-08-25 15:00:00', 'PASSED', 90.00, 'Reena Thomas', 'Confident and clear'),
( 6,  7, 1, 'TECHNICAL',        '2025-08-25 11:00:00', 'FAILED', 52.00, 'Vikas Nair',   'Needs more depth in databases'),
( 7,  8, 1, 'TECHNICAL',        '2025-08-25 11:45:00', 'PASSED', 87.00, 'Vikas Nair',   'Great coding speed'),
( 8,  8, 2, 'HR',               '2025-08-25 16:00:00', 'PASSED', 85.00, 'Reena Thomas', 'Good cultural fit'),
( 9, 11, 1, 'APTITUDE',         '2025-09-12 09:30:00', 'PASSED', 74.00, 'Online Test',  'Cleared cut-off'),
(10, 11, 2, 'TECHNICAL',        '2025-09-12 13:00:00', 'PASSED', 82.00, 'Suresh Babu',  'Solid circuits knowledge'),
(11, 16, 1, 'GROUP_DISCUSSION', '2025-09-26 10:00:00', 'PASSED', 70.00, 'Latha Menon',  'Active participant'),
(12, 16, 2, 'HR',               '2025-09-26 14:30:00', 'PASSED', 75.00, 'Latha Menon',  'Willing to relocate'),
(13, 20, 1, 'APTITUDE',         '2026-01-20 09:30:00', 'PASSED', 80.00, 'Online Test',  'Cleared cut-off'),
(14, 20, 2, 'TECHNICAL',        '2026-01-20 13:30:00', 'PENDING', NULL, 'Karan Shah',   'Scheduled');

-- ---------------------------------------------------------------------
-- Historic audit rows (triggers.sql will add new ones automatically).
INSERT INTO student_audit_log (student_id, action_type, old_cgpa, new_cgpa, details, changed_by, changed_at) VALUES
(3, 'UPDATE', 7.45, 7.60, 'CGPA revised after semester 7 results', 'registrar@localhost', '2025-07-20 09:00:00'),
(9, 'UPDATE', 7.10, 6.90, 'CGPA corrected after re-evaluation',    'registrar@localhost', '2025-07-22 11:30:00'),
(5, 'INSERT', NULL, 7.10, 'Late admission record created',         'admin@localhost',     '2025-06-30 10:00:00');

-- Row counts for a quick visual check
SELECT 'departments' AS table_name, COUNT(*) AS row_count FROM departments
UNION ALL SELECT 'students',          COUNT(*) FROM students
UNION ALL SELECT 'companies',         COUNT(*) FROM companies
UNION ALL SELECT 'placement_drives',  COUNT(*) FROM placement_drives
UNION ALL SELECT 'applications',      COUNT(*) FROM applications
UNION ALL SELECT 'interview_rounds',  COUNT(*) FROM interview_rounds
UNION ALL SELECT 'student_audit_log', COUNT(*) FROM student_audit_log;
