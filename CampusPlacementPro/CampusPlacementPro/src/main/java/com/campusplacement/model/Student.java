package com.campusplacement.model;

import java.math.BigDecimal;

/** Row of the students table (deptCode comes from the joined departments table). */
public record Student(int studentId, String rollNo, String firstName, String lastName,
                      String email, String phone, int deptId, String deptCode,
                      BigDecimal cgpa, int backlogs, int graduationYear) {

    @Override
    public String toString() {
        return "%d | %s | %s %s | %s | CGPA %s | backlogs %d"
                .formatted(studentId, rollNo, firstName, lastName, deptCode, cgpa, backlogs);
    }
}
