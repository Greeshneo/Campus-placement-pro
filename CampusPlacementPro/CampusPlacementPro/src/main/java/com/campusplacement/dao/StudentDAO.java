package com.campusplacement.dao;

import com.campusplacement.config.DBConnection;
import com.campusplacement.model.Student;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/** CRUD for students. Every method runs against MySQL through JDBC. */
public class StudentDAO {

    private static final String SELECT_BASE =
            "SELECT s.student_id, s.roll_no, s.first_name, s.last_name, s.email, s.phone, "
          + "s.dept_id, d.dept_code, s.cgpa, s.backlogs, s.graduation_year "
          + "FROM students s JOIN departments d ON d.dept_id = s.dept_id ";

    // ---------------------------------------------------------------- CREATE

    /** INSERT through a PreparedStatement; returns the generated student_id. */
    public int insert(Student s) throws SQLException {
        String sql = "INSERT INTO students (roll_no, first_name, last_name, email, phone, "
                   + "dept_id, cgpa, backlogs, graduation_year) VALUES (?,?,?,?,?,?,?,?,?)";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, s.rollNo());
            ps.setString(2, s.firstName());
            ps.setString(3, s.lastName());
            ps.setString(4, s.email());
            ps.setString(5, s.phone());
            ps.setInt(6, s.deptId());
            ps.setBigDecimal(7, s.cgpa());
            ps.setInt(8, s.backlogs());
            ps.setInt(9, s.graduationYear());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                return keys.next() ? keys.getInt(1) : -1;
            }
        }
    }

    /** INSERT through the stored procedure sp_add_student (CallableStatement, OUT parameter). */
    public int insertViaProcedure(Student s, String deptCode) throws SQLException {
        String call = "{CALL sp_add_student(?,?,?,?,?,?,?,?,?,?)}";
        try (Connection con = DBConnection.getConnection();
             CallableStatement cs = con.prepareCall(call)) {
            cs.setString(1, s.rollNo());
            cs.setString(2, s.firstName());
            cs.setString(3, s.lastName());
            cs.setString(4, s.email());
            cs.setString(5, s.phone());
            cs.setString(6, deptCode);
            cs.setBigDecimal(7, s.cgpa());
            cs.setInt(8, s.backlogs());
            cs.setInt(9, s.graduationYear());
            cs.registerOutParameter(10, Types.INTEGER);
            cs.execute();
            return cs.getInt(10);
        }
    }

    // ------------------------------------------------------------------ READ

    public List<Student> findAll() throws SQLException {
        return query(SELECT_BASE + "ORDER BY s.student_id");
    }

    public Optional<Student> findById(int id) throws SQLException {
        return query(SELECT_BASE + "WHERE s.student_id = ?", id).stream().findFirst();
    }

    /** LIKE search on first name, last name, roll number or email. */
    public List<Student> search(String keyword) throws SQLException {
        String like = "%" + keyword + "%";
        return query(SELECT_BASE + "WHERE s.first_name LIKE ? OR s.last_name LIKE ? "
                   + "OR s.roll_no LIKE ? OR s.email LIKE ? ORDER BY s.student_id",
                like, like, like, like);
    }

    /** WHERE + ORDER BY: students at or above a CGPA, best first. */
    public List<Student> findByMinCgpa(BigDecimal minCgpa) throws SQLException {
        return query(SELECT_BASE + "WHERE s.cgpa >= ? ORDER BY s.cgpa DESC", minCgpa);
    }

    // ---------------------------------------------------------------- UPDATE

    public boolean updateCgpa(int studentId, BigDecimal newCgpa) throws SQLException {
        String sql = "UPDATE students SET cgpa = ? WHERE student_id = ?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setBigDecimal(1, newCgpa);
            ps.setInt(2, studentId);
            return ps.executeUpdate() == 1;
        }
    }

    // ---------------------------------------------------------------- DELETE

    /** Applications of the student are removed by ON DELETE CASCADE. */
    public boolean delete(int studentId) throws SQLException {
        String sql = "DELETE FROM students WHERE student_id = ?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, studentId);
            return ps.executeUpdate() == 1;
        }
    }

    // --------------------------------------------------------------- helpers

    private List<Student> query(String sql, Object... params) throws SQLException {
        List<Student> list = new ArrayList<>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            for (int i = 0; i < params.length; i++) {
                ps.setObject(i + 1, params[i]);
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    private Student map(ResultSet rs) throws SQLException {
        return new Student(rs.getInt("student_id"), rs.getString("roll_no"),
                rs.getString("first_name"), rs.getString("last_name"),
                rs.getString("email"), rs.getString("phone"),
                rs.getInt("dept_id"), rs.getString("dept_code"),
                rs.getBigDecimal("cgpa"), rs.getInt("backlogs"),
                rs.getInt("graduation_year"));
    }
}
