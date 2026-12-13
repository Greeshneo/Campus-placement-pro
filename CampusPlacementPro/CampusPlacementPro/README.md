# CampusPlacementPro

A campus placement management system built around a **MySQL 8 database** (SQL layer) with a
**Java 17 / JDBC console application** (application layer). The two layers are separate:
all schema, constraints, business rules, views, procedures and triggers live in `database/`;
the Java code only connects, calls and displays.

```
CampusPlacementPro/
├── database/
│   ├── schema.sql            tables, keys, CHECKs, indexes
│   ├── sample_data.sql       15 students, 6 companies, 5 drives, 20 applications, 14 rounds
│   ├── views.sql             4 analytics views
│   ├── procedures.sql        3 stored procedures
│   ├── triggers.sql          audit + eligibility triggers
│   ├── queries.sql           the 24 demonstration queries
│   ├── tests.sql             44 self-checking SQL tests
│   └── SQL_DOCUMENTATION.md  what/why/tables/output/concept for every query
├── src/main/java/com/campusplacement/   config, model, dao, service, util, Main
├── src/main/resources/db.properties     JDBC URL / user / password
├── frontend/                 reserved for a web UI (phase 2, not built yet)
└── pom.xml
```

## 1. Build the database in MySQL Workbench

1. Open Workbench and connect to your local server.
2. For each file below: **File → Open SQL Script…**, then click the lightning bolt (**Ctrl+Shift+Enter**):
   1. `database/schema.sql`
   2. `database/sample_data.sql`
   3. `database/views.sql`
   4. `database/procedures.sql`
   5. `database/triggers.sql`
3. Click the refresh icon in the **Schemas** panel → expand `campus_placement_pro` to see tables, views, stored procedures and triggers. Right-click a table → *Select Rows* to browse the data.
4. Open `database/queries.sql` and run it (or one statement at a time with **Ctrl+Enter**). Each query produces its own result tab.
5. Open `database/tests.sql` and run it. The last two result tabs are the full PASS/FAIL list and the verdict (`ALL TESTS PASSED`).

Command-line alternative:

```bash
cd database
for f in schema sample_data views procedures triggers; do mysql -u root -p < $f.sql; done
mysql -u root -p -t < queries.sql
mysql -u root -p -t < tests.sql
```

`schema.sql` begins with `DROP DATABASE IF EXISTS campus_placement_pro`, so the whole set can be re-run at any time to reset the project.

## 2. Run the Java application

Requirements: JDK 17+, Maven 3.8+, the database from step 1.

1. Edit `src/main/resources/db.properties` (set `db.password`), or export `DB_URL`, `DB_USER`, `DB_PASSWORD`.
2. Run:

```bash
mvn compile exec:java
```

The console menu covers: list / add (PreparedStatement) / add (stored procedure) / LIKE search /
update CGPA / delete students; apply to a drive (stored procedure); change application status;
the four views; a 5-table JOIN report; subquery and window-function reports; the department
procedure report; and **"close a drive"**, which runs as one JDBC transaction (commit on success, rollback on any failure).

## 3. Business rules enforced by the database

* One application per student per drive – `UNIQUE (student_id, drive_id)`.
* Applications need an `OPEN` drive, CGPA ≥ drive minimum, backlogs ≤ drive maximum – trigger `trg_applications_before_insert` and procedure `sp_apply_to_drive`.
* CGPA 0–10, non-negative backlogs, score 0–100, deadline ≤ drive date – `CHECK` constraints.
* Deleting a student removes their applications and rounds (`ON DELETE CASCADE`); deleting a company or department that is still referenced is blocked (`RESTRICT`).
* Every insert/update/delete on students is recorded in `student_audit_log`.

## 4. What has been verified

* All SQL scripts were executed on MySQL 8.0.46: `queries.sql` ran with zero errors and `tests.sql` reports 44/44 passed.
* All Java sources compile with JDK 21 (`--release 17` target in the pom).
* The Java menu was exercised end to end against that MySQL server (insert via `PreparedStatement` and via stored procedure, search, update, duplicate-application rejection, status update, department report, view reports, and a transaction that rolled back on purpose). That run used the MariaDB JDBC driver because Maven Central was unreachable in the build sandbox; the `pom.xml` uses MySQL Connector/J 8.3.0 and I could not run `mvn` itself there, so the first `mvn compile exec:java` on your machine is the one step not yet exercised.

## 5. Scope notes

* Placement status is derived from applications rather than stored, which keeps the data normalized (see `SQL_DOCUMENTATION.md` §2).
* `frontend/` is intentionally empty for now; the DAO classes are ready to be exposed through a REST layer later.
