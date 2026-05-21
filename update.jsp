<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>Update Product – Basement 8</title>
    <link rel="stylesheet" href="css/update.css">
</head>
<body>
<div class="overlay">

    <div class="page-header">
        <a href="dash.jsp" class="back-btn">&#8592; Back</a>
        <h1>Products</h1>
        <div></div>
    </div>

    <div class="table-card">
        <table>
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Name</th>
                    <th>Category</th>
                    <th>Price (₹)</th>
                    <th>Stock</th>
                    <th>Description</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>
            <%
                try {
                    Class.forName("com.mysql.cj.jdbc.Driver");
                    conn = DriverManager.getConnection(
                        "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
                    );
                    ps = conn.prepareStatement("SELECT * FROM product ORDER BY product_id ASC");
                    rs = ps.executeQuery();

                    while(rs.next()){
            %>
                <tr>
                    <td><%= rs.getInt("product_id") %></td>
                    <td><%= rs.getString("name") %></td>
                    <td><%= rs.getString("category") %></td>
                    <td>₹<%= rs.getDouble("price") %></td>
                    <td><%= rs.getInt("stock") %></td>
                    <td class="desc-cell"><%= rs.getString("description") %></td>
                    <td>
                        <a href="update2.jsp?id=<%= rs.getInt("product_id") %>" class="update-btn">
                            Update
                        </a>
                    </td>
                </tr>
            <%
                    }
                } catch(Exception e){ %>
                    <tr><td colspan="7" class="error-cell">Database error: <%= e.getMessage() %></td></tr>
                <% } finally {
                    if(rs != null) try { rs.close(); } catch(SQLException ignored){}
                    if(ps != null) try { ps.close(); } catch(SQLException ignored){}
                    if(conn != null) try { conn.close(); } catch(SQLException ignored){}
                }
            %>
            </tbody>
        </table>
    </div>

</div>
</body>
</html>