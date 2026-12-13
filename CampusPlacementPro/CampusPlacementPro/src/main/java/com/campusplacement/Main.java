package com.campusplacement;

import com.campusplacement.dao.ApplicationDAO;
import com.campusplacement.dao.ReportDAO;
import com.campusplacement.dao.StudentDAO;
import com.campusplacement.model.Student;
import com.campusplacement.service.PlacementService;
import com.campusplacement.util.TablePrinter;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Scanner;

/** Console front end. All data is read from and written to MySQL via JDBC. */
public class Main {

    private static final Scanner IN = new Scanner(System.in);
    private static final StudentDAO STUDENTS = new StudentDAO();
    private static final ApplicationDAO APPLICATIONS = new ApplicationDAO();
    private static final ReportDAO REPORTS = new ReportDAO();
    private static final PlacementService SERVICE = new PlacementService();

    public static void main(String[] args) {
        System.out.println("=== CampusPlacementPro (MySQL + JDBC) ===");
        boolean running = true;
        while (running) {
            printMenu();
            String choice = ask("Choose").trim();
            try {
                switch (choice) {
                    case "1"  -> STUDENTS.findAll().forEach(System.out::println);
                    case "2"  -> addStudent(false);
                    case "3"  -> addStudent(true);
                    case "4"  -> STUDENTS.search(ask("Search text")).forEach(System.out::println);
                    case "5"  -> updateCgpa();
                    case "6"  -> deleteStudent();
                    case "7"  -> System.out.println(
                            APPLICATIONS.apply(askInt("Student id"), askInt("Drive id")));
                    case "8"  -> updateApplicationStatus();
                    case "9"  -> TablePrinter.print(REPORTS.departmentSummary());
                    case "10" -> TablePrinter.print(REPORTS.companySummary());
                    case "11" -> TablePrinter.print(REPORTS.studentApplicationStatus());
                    case "12" -> TablePrinter.print(REPORTS.unplacedStudents());
                    case "13" -> TablePrinter.print(REPORTS.fullPlacementReport());
                    case "14" -> TablePrinter.print(REPORTS.aboveAverageCgpa());
                    case "15" -> TablePrinter.print(REPORTS.cgpaRankByDepartment());
                    case "16" -> TablePrinter.print(REPORTS.departmentReport(ask("Department code (e.g. CSE)")));
                    case "17" -> closeDrive();
                    case "0"  -> running = false;
                    default   -> System.out.println("Unknown option.");
                }
            } catch (SQLException e) {
                System.out.println("Database error [" + e.getSQLState() + "/" + e.getErrorCode() + "]: "
                        + e.getMessage());
            } catch (IllegalArgumentException e) {
                System.out.println("Invalid input: " + e.getMessage());
            }
        }
        System.out.println("Goodbye.");
    }

    private static void printMenu() {
        System.out.println("""

                --- Students (CRUD) ---
                 1 List all            2 Add (PreparedStatement)   3 Add (stored procedure)
                 4 Search (LIKE)       5 Update CGPA               6 Delete
                --- Applications ---
                 7 Apply to drive (stored procedure)   8 Update application status
                --- Analytics ---
                 9 Department summary (view)    10 Company summary (view)
                11 Application status (view)    12 Unplaced students (view)
                13 Full placement report (5-table JOIN)
                14 Above-average CGPA (subquery)  15 CGPA rank per department (window fn)
                16 Department report (stored procedure)
                --- Transactions ---
                17 Close a drive and declare results (commit / rollback)
                 0 Exit""");
    }

    private static void addStudent(boolean useProcedure) throws SQLException {
        String deptCode = ask("Department code (CSE, IT, ECE, MECH, EEE)").toUpperCase();
        int deptId = switch (deptCode) {
            case "CSE" -> 1; case "IT" -> 2; case "ECE" -> 3; case "MECH" -> 4; case "EEE" -> 5;
            default -> throw new IllegalArgumentException("Unknown department " + deptCode);
        };
        Student s = new Student(0, ask("Roll no"), ask("First name"), ask("Last name"),
                ask("Email"), ask("Phone (10 digits)"), deptId, deptCode,
                new BigDecimal(ask("CGPA")), askInt("Backlogs"), askInt("Graduation year"));
        int id = useProcedure ? STUDENTS.insertViaProcedure(s, deptCode) : STUDENTS.insert(s);
        System.out.println("Created student with id " + id);
    }

    private static void updateCgpa() throws SQLException {
        int id = askInt("Student id");
        boolean ok = STUDENTS.updateCgpa(id, new BigDecimal(ask("New CGPA")));
        System.out.println(ok ? "Updated (audit trigger logged the change)." : "No such student.");
    }

    private static void deleteStudent() throws SQLException {
        int id = askInt("Student id");
        System.out.println(STUDENTS.delete(id) ? "Deleted." : "No such student.");
    }

    private static void updateApplicationStatus() throws SQLException {
        int id = askInt("Application id");
        String status = ask("New status " + ApplicationDAO.STATUSES).toUpperCase();
        System.out.println(APPLICATIONS.updateStatus(id, status) ? "Updated." : "No such application.");
    }

    private static void closeDrive() throws SQLException {
        int driveId = askInt("Drive id");
        List<Integer> selected = new ArrayList<>();
        for (String part : ask("Selected application ids (comma separated, blank for none)").split(",")) {
            if (!part.isBlank()) selected.add(Integer.parseInt(part.trim()));
        }
        SERVICE.closeDrive(driveId, selected);
        System.out.println("Drive closed; transaction committed.");
    }

    private static String ask(String prompt) {
        System.out.print(prompt + ": ");
        return IN.hasNextLine() ? IN.nextLine() : "0";
    }

    private static int askInt(String prompt) {
        try {
            return Integer.parseInt(ask(prompt).trim());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("a whole number is required");
        }
    }
}
