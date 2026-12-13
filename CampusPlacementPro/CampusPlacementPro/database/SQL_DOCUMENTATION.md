# CampusPlacementPro – SQL Documentation

Database: `campus_placement_pro` (MySQL 8.0+, InnoDB, utf8mb4).
Every "expected output" below was produced by running the scripts on MySQL 8.0.

## 1. Files and run order

| Order | File | Purpose |
|---|---|---|
| 1 | `schema.sql` | Drops/creates the database, tables, keys, constraints, indexes |
| 2 | `sample_data.sql` | 5 departments, 15 students, 6 companies, 5 drives, 20 applications, 14 interview rounds, 3 audit rows |
| 3 | `views.sql` | The 4 required analytics views |
| 4 | `procedures.sql` | `sp_add_student`, `sp_apply_to_drive`, `sp_department_report` |
| 5 | `triggers.sql` | Audit triggers + eligibility trigger (loaded last so sample data is not audited) |
| 6 | `queries.sql` | The 24 demonstration queries (re-runnable) |
| any | `tests.sql` | 44 self-checking tests, ends with a PASS/FAIL table, leaves data untouched |

In MySQL Workbench: *File → Open SQL Script…*, then press the lightning-bolt button (**Ctrl+Shift+Enter**).
Then refresh the **Schemas** panel to see `campus_placement_pro` and its tables, views, procedures and triggers.

## 2. Database design

```mermaid
erDiagram
    departments ||--o{ students : "has"
    companies   ||--o{ placement_drives : "runs"
    students    ||--o{ applications : "submits"
    placement_drives ||--o{ applications : "receives"
    applications ||--o{ interview_rounds : "has"
    students ||..o{ student_audit_log : "logged by triggers (no FK)"
```

| Table | Rows | Key constraints |
|---|---|---|
| `departments` | 5 | PK `dept_id`; UNIQUE `dept_code`, `dept_name` |
| `students` | 15 | PK; UNIQUE `roll_no`, `email`; FK → departments (RESTRICT); CHECK cgpa 0–10, backlogs ≥ 0, year range, email/phone format |
| `companies` | 6 | PK; UNIQUE name, contact email; CHECK email format |
| `placement_drives` | 5 | PK; FK → companies (RESTRICT); CHECK package > 0, min_cgpa 0–10, vacancies > 0, `registration_deadline <= drive_date`; ENUM status |
| `applications` | 20 | PK; **UNIQUE (student_id, drive_id)**; FK → students (CASCADE), FK → drives (RESTRICT); ENUM status DEFAULT `APPLIED` |
| `interview_rounds` | 14 | PK; UNIQUE (application_id, round_number); FK → applications (CASCADE); CHECK score 0–100, a non-PENDING result needs a score |
| `student_audit_log` | 3+ | PK; intentionally **no FK**, so history survives deleted students |

**Normalization**
* **1NF** – every column holds one atomic value; no repeating groups (rounds are rows, not `round1, round2` columns).
* **2NF** – tables with single-column keys cannot have partial dependencies. `applications` and `interview_rounds` carry only attributes of the whole application (status, result, score).
* **3NF** – department name/HOD live in `departments`; company city/industry in `companies`; package/eligibility in `placement_drives`. Nothing non-key depends on another non-key column.
* Placement status is **derived** (from `applications.status`), not stored, so it cannot go out of sync with the applications.

**Indexes** – PK/UNIQUE constraints create indexes automatically. Extra indexes: `students(dept_id)`, `students(cgpa)`, `students(last_name, first_name)`, `placement_drives(company_id)`, `placement_drives(status, drive_date)`, `applications(drive_id)`, `applications(status)`, `interview_rounds(round_type, result)`, `student_audit_log(student_id, changed_at)`, `companies(industry)`. They serve the join columns, the filters and the sort orders used in the queries.

## 3. Query documentation (`queries.sql`)

### Basic SQL

| # | What it does / why | Tables | Expected output | Concept |
|---|---|---|---|---|
| Q1 | Inserts two new students in one statement; shows how new records enter the system. | students | 2 rows affected | `INSERT … VALUES` (multi-row) |
| Q2 | Lists every student with department code, so staff can review the whole cohort. | students, departments | 17 rows (15 + the 2 from Q1) | `SELECT`, `JOIN`, `ORDER BY` |
| Q3 | Corrects one student's CGPA after re-evaluation; fires the audit trigger. | students | CP2021016 shows `8.05` | `UPDATE … WHERE` |
| Q4 | Removes the demo students so the data returns to its baseline. | students | count back to 15 | `DELETE … WHERE … IN` |
| Q5 | Finds students by partial text (name starting with *S* or e-mail containing *raj*). | students | 3 rows: Karthik Raja, Sneha Iyer, Surya Prakash | `LIKE`, `%` wildcard, `OR` |
| Q6 | Shortlists strong CSE/IT candidates (CGPA ≥ 8, no backlogs), best first. | students, departments | 4 rows: Meera 9.20, Priya 9.00, Aarav 8.90, Divya 8.40 | `WHERE`, `IN`, `AND`, `ORDER BY` |

### Intermediate SQL

| # | What it does / why | Tables | Expected output | Concept |
|---|---|---|---|---|
| Q7 | Pairs each student with their applications; basis for per-student tracking. | students, applications | 20 rows | `INNER JOIN` |
| Q8 | Finds students who never applied, so the placement cell can follow up. | students, applications | 3 rows: CP2021009, CP2021014, CP2021015 | `LEFT JOIN … IS NULL` (anti-join) |
| Q9 | Lists every company with its drives; companies without drives still appear. | placement_drives, companies | 6 rows; Zephyr Cloud Labs has NULL drive columns | `RIGHT JOIN` |
| Q10 | Headcount and placed students per department. | departments, students, applications | CSE 3/2, MECH 3/2, ECE 3/1, EEE 3/1, IT 3/1 | `GROUP BY`, `COUNT(DISTINCT …)`, conditional count |
| Q11 | Keeps only departments with ≥ 2 offers. | applications, students, departments | CSE 2, MECH 2 | `HAVING` (filters groups, unlike `WHERE`) |
| Q12 | Summary statistics of students and drives. | students; placement_drives | 15 students, avg 7.83, min 6.50, max 9.20, 4 backlogs; 5 drives, 28 vacancies, avg 8.14, 5.20–12.00 LPA | `COUNT SUM AVG MIN MAX` |
| Q13 | Departments that have students; graduation years in use. | students, departments | 5 department names; one year (2026) | `DISTINCT` |
| Q14 | Students in a CGPA band (inclusive). | students | 5 rows: 8.40, 8.10, 8.00, 7.80, 7.60 | `BETWEEN` |

### Advanced SQL

| # | What it does / why | Tables | Expected output | Concept |
|---|---|---|---|---|
| Q15 | Students above the cohort average (7.83). | students | 7 rows (9.20 … 8.00) | Scalar subquery |
| Q16 | Topper of each department; inner query depends on the outer row. | students, departments | CSE Meera 9.20, ECE Arjun 8.10, EEE Rohit 8.60, IT Priya 9.00, MECH Harini 8.00 | Correlated subquery |
| Q17 | Labels each student *Placed / In Process / Not Placed / Not Applied* plus a CGPA band. | students, applications | Placed 7, In Process 1, Not Placed 4, Not Applied 3 | `CASE`, `LEFT JOIN`, `GROUP BY` |
| Q18 | Department placement % built from two named steps (`dept_stats`, `placed`) – easier to read than nested subqueries. | departments, students, applications | 5 rows; CSE and MECH 66.67 %, others 33.33 % | CTE (`WITH`) |
| Q19 | (a) Rank students inside their department; (b) rank technical-round scores. | students, departments; interview_rounds, applications | (a) 15 rows, rank restarts at 1 per department; (b) 6 rows, scores 91, 87, 82, 82, 52, 45 → ranks 1, 2, **3, 3, 5, 6** | `ROW_NUMBER`, `RANK`, `OVER (PARTITION BY … ORDER BY …)` |
| Q20 | The full placement report management reads: student, department, company, role, package, status, interview summary. | applications, students, departments, placement_drives, companies, interview_rounds | 20 rows | Five-table JOIN + derived table |
| Q21 | (a) Change then `ROLLBACK` → data unchanged; (b) change, `SAVEPOINT`, partial rollback, `COMMIT`; then the value is restored. | applications, students | (a) `SELECTED` inside, `REJECTED` after; (b) 7.90 after commit | `START TRANSACTION`, `COMMIT`, `ROLLBACK`, `SAVEPOINT` (ACID) |
| Q22 | Reads the four analytics views. | the 4 views | 5 / 6 / 7 / 8 rows (7 = SELECTED applications; 8 = unplaced students) | Views |
| Q23 | Adds a student via procedure, applies to a drive (success, duplicate, ineligible, closed), runs a department report. | students, applications, placement_drives | New id returned; messages `SUCCESS…`, `REJECTED: … already applied`, `REJECTED: CGPA 6.50 is below required 7.50`, `REJECTED: drive is COMPLETED` | Stored procedures, `OUT` params, `SIGNAL` |
| Q24 | Updates a CGPA twice and shows the audit rows written automatically. | students, student_audit_log | Two new `UPDATE` rows with old/new CGPA and `root@localhost` | Triggers |

## 4. Views (`views.sql`)

| View | What / why | Tables | Expected output |
|---|---|---|---|
| `department_placement_summary` | Headcount, placed, unplaced, placement %, average CGPA, highest and average package per department. Used by the placement officer's dashboard. A derived table with one row per placed student prevents double-counting. | departments, students, applications, placement_drives | 5 rows; CSE 3 / 2 / 66.67 %, highest 12.00 |
| `company_recruitment_summary` | Drives, applications, selections, selection rate, top package per company (including companies without drives). | companies, placement_drives, applications | 6 rows; TechNova 5 apps / 1 selected |
| `student_application_status` | One row per application with company, role, package, status and rounds attempted/passed. Student-facing status page. | applications, students, departments, placement_drives, companies, interview_rounds | 20 rows |
| `unplaced_students` | Students with no offer, labelled *Not Applied / In Process / Not Placed*, for targeted training. | students, departments, applications | 8 rows |

Concepts: `CREATE VIEW`, aggregation inside views, derived tables, `NOT EXISTS`.

## 5. Stored procedures (`procedures.sql`)

| Procedure | What / why | Concepts |
|---|---|---|
| `sp_add_student(…, OUT p_student_id)` | Takes a department **code**, resolves it to an id, validates it and inserts; returns the new id. Keeps insert rules in the database. | `IN`/`OUT`, `SIGNAL SQLSTATE '45000'`, `LAST_INSERT_ID()` |
| `sp_apply_to_drive(student, drive, OUT result)` | Checks student/drive exist, drive is `OPEN`, CGPA and backlog limits, then inserts. A duplicate is caught by a handler for error 1062 and reported as a message. | `DECLARE … HANDLER`, `LEAVE`, `CONCAT` |
| `sp_department_report(dept_code)` | Returns one result set: each student of the department with offers, best package and status. | Procedure returning a result set |

None of them commits or starts a transaction, so the caller (Workbench or JDBC) controls transaction boundaries.

## 6. Triggers (`triggers.sql`)

| Trigger | Event | Behaviour |
|---|---|---|
| `trg_students_after_insert` | AFTER INSERT on students | Writes an `INSERT` audit row |
| `trg_students_after_update` | AFTER UPDATE on students | If CGPA or backlogs changed, writes an `UPDATE` row with old and new CGPA |
| `trg_students_after_delete` | AFTER DELETE on students | Writes a `DELETE` row (the log has no FK, so it is kept) |
| `trg_applications_before_insert` | BEFORE INSERT on applications | Raises error 1644 when the drive is not `OPEN`, CGPA is below the minimum, or backlogs exceed the limit – enforced even for plain `INSERT`s |

## 7. Testing (`tests.sql`)

44 checks, grouped as: Tables (3), Foreign keys (6), Constraints (8), Triggers (4), CRUD (3), Joins (4), Aggregates (4), Views (4), Procedures (5), Transactions (3). Each "must fail" test (foreign-key violation, duplicate application, CHECK violation, ineligible application) runs through a helper procedure that expects an error. The duplicate-application test first inserts a valid application and then asserts that the second insert is stopped by `uq_application_student_drive` (not by a trigger). Data changes happen inside a transaction that is rolled back; the last block proves the rollback explicitly. The final result set shows `ALL TESTS PASSED` or lists failing tests.

## 8. JDBC mapping (Java layer)

| Java | SQL object | JDBC feature |
|---|---|---|
| `DBConnection` | – | `DriverManager.getConnection` |
| `StudentDAO.insert / findAll / search / updateCgpa / delete` | `students`, `departments` | `PreparedStatement`, `ResultSet`, generated keys |
| `StudentDAO.insertViaProcedure` | `sp_add_student` | `CallableStatement` with `OUT` parameter |
| `ApplicationDAO.apply` | `sp_apply_to_drive` | `CallableStatement` |
| `ApplicationDAO.updateStatus / delete` | `applications` | `PreparedStatement` |
| `ReportDAO.*` | the 4 views, JOIN/subquery/window queries, `sp_department_report` | `ResultSetMetaData`, `CallableStatement` returning a result set |
| `PlacementService.closeDrive` | `placement_drives`, `applications` | `setAutoCommit(false)`, `commit()`, `rollback()` |
