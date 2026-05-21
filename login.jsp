<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    String errorMessage = "";

    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String username = request.getParameter("username");
        String password = request.getParameter("password");

        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;

        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );

            String sql = "SELECT * FROM users WHERE username = ? AND password = ?";
            ps = conn.prepareStatement(sql);
            ps.setString(1, username);
            ps.setString(2, password);
            rs = ps.executeQuery();

            if (rs.next()) {
                session.setAttribute("username", username);
                response.sendRedirect("dash.jsp");
                return;
            } else {
                errorMessage = "Invalid username or password.";
            }

        } catch (Exception e) {
            errorMessage = "Database error: " + e.getMessage();
        } finally {
            if (rs != null) try { rs.close(); } catch (SQLException ignored) {}
            if (ps != null) try { ps.close(); } catch (SQLException ignored) {}
            if (conn != null) try { conn.close(); } catch (SQLException ignored) {}
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>Login – Basement 8 Inventory</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
<div class="overlay"></div>
<div class="card">
    <h2>Basement 8 Inventory</h2>
    <p>Sign in to your account</p>

    <% if (!errorMessage.isEmpty()) { %>
        <div class="error-msg"><%= errorMessage %></div>
    <% } %>

    <form method="post" action="login.jsp">
        <div class="input-box">
            <input type="text" name="username" required>
            <label>Username</label>
        </div>
        <div class="input-box">
            <input type="password" name="password" id="password" required>
            <label>Password</label>
            <span onclick="togglePassword()">👁</span>
        </div>
        <button type="submit">Login</button>
    </form>
</div>

<script>
function togglePassword() {
    const p = document.getElementById("password");
    p.type = p.type === "password" ? "text" : "password";
}
</script>
</body>
</html>