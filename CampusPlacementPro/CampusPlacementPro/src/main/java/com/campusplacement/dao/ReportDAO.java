package com.campusplacement.dao;

import com.campusplacement.config.DBConnection;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Read-only analytics: views, JOIN reports, subqueries and a stored-procedure report. */
public class ReportDAO {

    public List<Map<String, Object>> departmentSummary() throws SQLException {
        return run("SELECT * FROM department_placement_summary ORDER BY placement_percentage DESC");
    }

    public List<Map<String, Object>> companySummary() throws SQLException {
        return run("SELECT * FROM company_recruitment_summary ORDER BY students_selected DESC, company_name");
    }

    public List<Map<String, Object>> studentApplicationStatus() throws SQLException {
        return run("SELECT * FROM student_application_status ORDER BY roll_no, application_id");
    }

    public List<Map<String, Object>> unplacedStudents() throws SQLException {
        return run("SELECT * FROM unplaced_students ORDER BY current_status, cgpa DESC");
    }

    /** Five-table JOIN: students, departments, applications, drives, companies. */
    public List<Map<String, Object>> fullPlacementReport() throws SQLException {
        return run("SELECT s.roll_no, CONCAT(s.first_name,' ',s.last_name) AS student_name, "
                 + "d.dept_code, c.company_name, pd.job_title, pd.package_lpa, a.status "
                 + "FROM applications a "
                 + "JOIN students s ON s.student_id = a.student_id "
                 + "JOIN departments d ON d.dept_id = s.dept_id "
                 + "JOIN placement_drives pd ON pd.drive_id = a.drive_id "
                 + "JOIN companies c ON c.company_id = pd.company_id "
                 + "ORDER BY c.company_name, a.status, s.roll_no");
    }

    /** Subquery: students above the average CGPA. */
    public List<Map<String, Object>> aboveAverageCgpa() throws SQLException {
        return run("SELECT roll_no, first_name, last_name, cgpa FROM students "
                 + "WHERE cgpa > (SELECT AVG(cgpa) FROM students) ORDER BY cgpa DESC");
    }

    /** Window function: CGPA rank inside each department. */
    public List<Map<String, Object>> cgpaRankByDepartment() throws SQLException {
        return run("SELECT d.dept_code, s.roll_no, s.cgpa, "
                 + "ROW_NUMBER() OVER (PARTITION BY s.dept_id ORDER BY s.cgpa DESC) AS rank_in_dept "
                 + "FROM students s JOIN departments d ON d.dept_id = s.dept_id "
                 + "ORDER BY d.dept_code, rank_in_dept");
    }

    /** CallableStatement that returns a result set (sp_department_report). */
    public List<Map<String, Object>> departmentReport(String deptCode) throws SQLException {
        try (Connection con = DBConnection.getConnection();
             CallableStatement cs = con.prepareCall("{CALL sp_department_report(?)}")) {
            cs.setString(1, deptCode);
            boolean hasResult = cs.execute();
            return hasResult ? toRows(cs.getResultSet()) : List.of();
        }
    }

    // --------------------------------------------------------------- helpers

    private List<Map<String, Object>> run(String sql, Object... params) throws SQLException {
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            for (int i = 0; i < params.length; i++) {
                ps.setObject(i + 1, params[i]);
            }
            try (ResultSet rs = ps.executeQuery()) {
                return toRows(rs);
            }
        }
    }

    private List<Map<String, Object>> toRows(ResultSet rs) throws SQLException {
        List<Map<String, Object>> rows = new ArrayList<>();
        ResultSetMetaData md = rs.getMetaData();
        int n = md.getColumnCount();
        while (rs.next()) {
            Map<String, Object> row = new LinkedHashMap<>();
            for (int i = 1; i <= n; i++) {
                row.put(md.getColumnLabel(i), rs.getObject(i));
            }
            rows.add(row);
        }
        return rows;
    }
}
