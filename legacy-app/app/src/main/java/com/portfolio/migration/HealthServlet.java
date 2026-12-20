package com.portfolio.migration;

import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Instant;

public class HealthServlet extends HttpServlet {
    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setContentType("application/json");
        resp.setCharacterEncoding("UTF-8");
        resp.setStatus(HttpServletResponse.SC_OK);
        String body = String.format(
            "{\"status\":\"UP\",\"service\":\"legacy-orders\",\"timestamp\":\"%s\"}",
            Instant.now().toString()
        );
        resp.getWriter().write(body);
    }
}
