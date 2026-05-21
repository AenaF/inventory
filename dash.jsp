<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    int cartCount = 0;
    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
        );
        ps = conn.prepareStatement("SELECT SUM(quantity) FROM cart");
        rs = ps.executeQuery();
        if(rs.next()) cartCount = rs.getInt(1);
    } catch(Exception e){
    } finally {
        if(rs != null)   try { rs.close();   } catch(SQLException ignored){}
        if(ps != null)   try { ps.close();   } catch(SQLException ignored){}
        if(conn != null) try { conn.close(); } catch(SQLException ignored){}
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>Dashboard – Basement 8</title>
  <link rel="stylesheet" href="css/dash.css">
</head>
<body>
<div class="overlay">

    <header>
        <div class="header-top">
            <h1>Basement 8</h1>
            <div class="header-right">
                <a href="cart.jsp" class="cart-btn">
                    &#128722; Cart
                    <% if(cartCount > 0){ %>
                        <span class="cart-badge"><%= cartCount %></span>
                    <% } %>
                </a>
                <a href="login.jsp" class="logout-btn">&#x2192; Logout</a>
            </div>
        </div>

        <p class="welcome-text">Welcome back, <span><%= session.getAttribute("username") %></span></p>

        <form action="search.jsp" method="get" class="search-box">
            <input type="text" name="query" placeholder="Search products..." />
            <button type="submit">Search</button>
        </form>
    </header>

    <!-- MAIN BUTTONS -->
    <main class="button-container">
        <a href="add.jsp" class="card-link">
            <button type="button" class="dashboard-btn">
                <span class="btn-icon">+</span>
                <span class="btn-label">Add</span>
            </button>
        </a>
        <a href="product.jsp" class="card-link">
            <button type="button" class="dashboard-btn">
                <span class="btn-icon">&#128230;</span>
                <span class="btn-label">Products</span>
            </button>
        </a>
        <a href="update.jsp" class="card-link">
            <button type="button" class="dashboard-btn">
                <span class="btn-icon">&#9998;</span>
                <span class="btn-label">Update</span>
            </button>
        </a>
        <a href="delete.jsp" class="card-link">
            <button type="button" class="dashboard-btn">
                <span class="btn-icon">&#128465;</span>
                <span class="btn-label">Delete</span>
            </button>
        </a>
    </main>

    <!-- BOTTOM SECTION -->
    <div class="bottom-section">
        <a href="bill.jsp" class="bottom-btn billing-btn">
            &#9635; Billing
        </a>
        <a href="cart.jsp" class="bottom-btn cart-main-btn">
            &#128722; Cart
            <% if(cartCount > 0){ %>
                <span class="cart-badge-lg"><%= cartCount %> items</span>
            <% } %>
        </a>
        <a href="sales.jsp" class="bottom-btn sales-btn">
            &#128200; Sales
        </a>
    </div>

</div>
</body>
</html>