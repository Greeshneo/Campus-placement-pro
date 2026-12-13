package com.campusplacement.service;

import com.campusplacement.config.DBConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;

/** Multi-statement business operations that need a JDBC transaction. */
public class PlacementService {

    /**
     * Declares the results of a drive atomically:
     * 1) listed applications become SELECTED,
     * 2) every other APPLIED/SHORTLISTED application of the drive becomes REJECTED,
     * 3) the drive becomes COMPLETED.
     * If any step fails the whole thing is rolled back.
     */
    public void closeDrive(int driveId, List<Integer> selectedApplicationIds) throws SQLException {
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);                    // BEGIN
            try {
                try (PreparedStatement check = con.prepareStatement(
                        "SELECT status FROM placement_drives WHERE drive_id = ? FOR UPDATE")) {
                    check.setInt(1, driveId);
                    try (ResultSet rs = check.executeQuery()) {
                        if (!rs.next()) {
                            throw new SQLException("Drive " + driveId + " does not exist");
                        }
                        if ("COMPLETED".equals(rs.getString(1))) {
                            throw new SQLException("Drive " + driveId + " is already COMPLETED");
                        }
                    }
                }
                try (PreparedStatement select = con.prepareStatement(
                        "UPDATE applications SET status = 'SELECTED' "
                      + "WHERE application_id = ? AND drive_id = ?")) {
                    for (int appId : selectedApplicationIds) {
                        select.setInt(1, appId);
                        select.setInt(2, driveId);
                        if (select.executeUpdate() != 1) {
                            throw new SQLException("Application " + appId
                                    + " does not belong to drive " + driveId);
                        }
                    }
                }
                try (PreparedStatement reject = con.prepareStatement(
                        "UPDATE applications SET status = 'REJECTED' "
                      + "WHERE drive_id = ? AND status IN ('APPLIED','SHORTLISTED')")) {
                    reject.setInt(1, driveId);
                    reject.executeUpdate();
                }
                try (PreparedStatement complete = con.prepareStatement(
                        "UPDATE placement_drives SET status = 'COMPLETED' WHERE drive_id = ?")) {
                    complete.setInt(1, driveId);
                    complete.executeUpdate();
                }
                con.commit();                            // COMMIT
            } catch (SQLException | RuntimeException e) {
                con.rollback();                          // ROLLBACK
                throw e;
            } finally {
                con.setAutoCommit(true);
            }
        }
    }
}
