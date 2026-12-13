package com.campusplacement.config;

import java.io.IOException;
import java.io.InputStream;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;

/** Opens JDBC connections with DriverManager. Settings come from db.properties or env vars. */
public final class DBConnection {

    private static final Properties PROPS = new Properties();

    static {
        try (InputStream in = DBConnection.class.getResourceAsStream("/db.properties")) {
            if (in == null) {
                throw new IllegalStateException("db.properties not found on the classpath");
            }
            PROPS.load(in);
        } catch (IOException e) {
            throw new ExceptionInInitializerError(e);
        }
    }

    private DBConnection() { }

    private static String setting(String envName, String propName) {
        String fromEnv = System.getenv(envName);
        return (fromEnv != null && !fromEnv.isBlank()) ? fromEnv : PROPS.getProperty(propName);
    }

    /** Caller must close the returned connection (use try-with-resources). */
    public static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(
                setting("DB_URL", "db.url"),
                setting("DB_USER", "db.user"),
                setting("DB_PASSWORD", "db.password"));
    }
}
