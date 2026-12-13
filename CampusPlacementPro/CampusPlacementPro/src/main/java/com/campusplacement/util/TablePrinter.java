package com.campusplacement.util;

import java.util.List;
import java.util.Map;

/** Prints List<Map> query results as an aligned text table. */
public final class TablePrinter {

    private TablePrinter() { }

    public static void print(List<Map<String, Object>> rows) {
        if (rows.isEmpty()) {
            System.out.println("(no rows)");
            return;
        }
        List<String> cols = List.copyOf(rows.get(0).keySet());
        int[] width = new int[cols.size()];
        for (int i = 0; i < cols.size(); i++) {
            width[i] = cols.get(i).length();
            for (Map<String, Object> r : rows) {
                width[i] = Math.max(width[i], String.valueOf(r.get(cols.get(i))).length());
            }
        }
        StringBuilder line = new StringBuilder("+");
        for (int w : width) line.append("-".repeat(w + 2)).append('+');
        System.out.println(line);
        printRow(cols, width, null);
        System.out.println(line);
        for (Map<String, Object> r : rows) printRow(cols, width, r);
        System.out.println(line);
        System.out.println(rows.size() + " row(s)");
    }

    private static void printRow(List<String> cols, int[] width, Map<String, Object> row) {
        StringBuilder sb = new StringBuilder("|");
        for (int i = 0; i < cols.size(); i++) {
            String v = row == null ? cols.get(i) : String.valueOf(row.get(cols.get(i)));
            sb.append(' ').append(v).append(" ".repeat(width[i] - v.length())).append(" |");
        }
        System.out.println(sb);
    }
}
