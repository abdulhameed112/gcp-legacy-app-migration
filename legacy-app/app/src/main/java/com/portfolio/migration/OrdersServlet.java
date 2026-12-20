package com.portfolio.migration;

import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.List;

public class OrdersServlet extends HttpServlet {
    private static String env(String key, String fallback) {
        String val = System.getenv(key);
        return (val == null || val.isBlank()) ? fallback : val;
    }

    private static String escapeJson(String input) {
        return input == null ? "" : input.replace("\\", "\\\\").replace("\"", "\\\"");
    }

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setContentType("application/json");
        resp.setCharacterEncoding("UTF-8");

        String host = env("DB_HOST", "mysql");
        String port = env("DB_PORT", "3306");
        String db = env("DB_NAME", "orders_db");
        String user = env("DB_USER", "appuser");
        String password = env("DB_PASSWORD", "apppassword");
        String jdbcUrl = String.format("jdbc:mysql://%s:%s/%s?useSSL=false&allowPublicKeyRetrieval=true", host, port, db);

        List<String> rows = new ArrayList<>();
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            try (Connection conn = DriverManager.getConnection(jdbcUrl, user, password);
                 PreparedStatement ps = conn.prepareStatement(
                     "SELECT id, order_ref, customer_name, amount, status FROM orders ORDER BY id"
                 );
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    rows.add(String.format(
                        "{\"id\":%d,\"order_ref\":\"%s\",\"customer_name\":\"%s\",\"amount\":%.2f,\"status\":\"%s\"}",
                        rs.getInt("id"),
                        escapeJson(rs.getString("order_ref")),
                        escapeJson(rs.getString("customer_name")),
                        rs.getDouble("amount"),
                        escapeJson(rs.getString("status"))
                    ));
                }
            }
            resp.setStatus(HttpServletResponse.SC_OK);
            resp.getWriter().write("[" + String.join(",", rows) + "]");
        } catch (Exception ex) {
            resp.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            resp.getWriter().write("{\"error\":\"" + escapeJson(ex.getMessage()) + "\"}");
        }
    }
}
