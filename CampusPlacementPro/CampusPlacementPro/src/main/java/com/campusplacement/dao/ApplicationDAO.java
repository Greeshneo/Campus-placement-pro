package com.campusplacement.dao;

import com.campusplacement.config.DBConnection;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Types;
import java.util.Set;

/** Create / update / delete for applications. */
public class ApplicationDAO {

    public static final Set<String> STATUSES =
            Set.of("APPLIED", "SHORTLISTED", "SELECTED", "REJECTED", "WITHDRAWN");

    /**
     * Applies through sp_apply_to_drive; the business rules live in the database
     * (CGPA, backlogs, drive OPEN, duplicate check).
     * @return message such as "SUCCESS: application #21 created" or "REJECTED: ..."
     */
    public String apply(int studentId, int driveId) throws SQLException {
        try (Connection con = DBConnection.getConnection();
             CallableStatement cs = con.prepareCall("{CALL sp_apply_to_drive(?,?,?)}")) {
            cs.setInt(1, studentId);
            cs.setInt(2, driveId);
            cs.registerOutParameter(3, Types.VARCHAR);
            cs.execute();
            return cs.getString(3);
        }
    }

    public boolean updateStatus(int applicationId, String newStatus) throws SQLException {
        if (!STATUSES.contains(newStatus)) {
            throw new IllegalArgumentException("Status must be one of " + STATUSES);
        }
        String sql = "UPDATE applications SET status = ? WHERE application_id = ?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, newStatus);
            ps.setInt(2, applicationId);
            return ps.executeUpdate() == 1;
        }
    }

    public boolean delete(int applicationId) throws SQLException {
        String sql = "DELETE FROM applications WHERE application_id = ?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, applicationId);
            return ps.executeUpdate() == 1;
        }
    }
}
