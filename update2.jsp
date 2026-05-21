<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String successMessage = "";
    String errorMessage   = "";

    String productId   = request.getParameter("id");
    String name        = "";
    String category    = "";
    String price       = "";
    String stock       = "";
    String description = "";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    // ── HANDLE UPDATE FORM SUBMIT ──
    if("POST".equalsIgnoreCase(request.getMethod())){
        productId   = request.getParameter("productId");
        name        = request.getParameter("name");
        category    = request.getParameter("category");
        price       = request.getParameter("price");
        stock       = request.getParameter("stock");
        description = request.getParameter("description");

        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );

            String sql = "UPDATE product SET name=?, category=?, price=?, stock=?, description=? WHERE product_id=?";
            ps = conn.prepareStatement(sql);
            ps.setString(1, name);
            ps.setString(2, category);
            ps.setDouble(3, Double.parseDouble(price));
            ps.setInt(4, Integer.parseInt(stock));
            ps.setString(5, description);
            ps.setInt(6, Integer.parseInt(productId));

            int rows = ps.executeUpdate();

            if(rows > 0){
                successMessage = "Product updated successfully! Redirecting...";
            } else {
                errorMessage = "Update failed. Please try again.";
            }

        } catch(Exception e){
            errorMessage = "Database error: " + e.getMessage();
        } finally {
            if(ps != null) try { ps.close(); } catch(SQLException ignored){}
            if(conn != null) try { conn.close(); } catch(SQLException ignored){}
        }

    // ── LOAD PRODUCT DETAILS ON PAGE OPEN ──
    } else {
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );

            ps = conn.prepareStatement("SELECT * FROM product WHERE product_id = ?");
            ps.setInt(1, Integer.parseInt(productId));
            rs = ps.executeQuery();

            if(rs.next()){
                name        = rs.getString("name");
                category    = rs.getString("category");
                price       = String.valueOf(rs.getDouble("price"));
                stock       = String.valueOf(rs.getInt("stock"));
                description = rs.getString("description");
            }

        } catch(Exception e){
            errorMessage = "Database error: " + e.getMessage();
        } finally {
            if(rs != null) try { rs.close(); } catch(SQLException ignored){}
            if(ps != null) try { ps.close(); } catch(SQLException ignored){}
            if(conn != null) try { conn.close(); } catch(SQLException ignored){}
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>Edit Product – Basement 8</title>
    <link rel="stylesheet" href="css/update.css">
</head>
<body>
<div class="overlay">

    <div class="page-header">
        <a href="update.jsp" class="back-btn">&#8592; Back</a>
        <h1>Edit Product</h1>
        <div></div>
    </div>

    <div class="form-card">

        <% if(!successMessage.isEmpty()){ %>
            <div class="success-msg"><%= successMessage %></div>
            <script>
                setTimeout(function(){
                    window.location.href = "product.jsp";
                }, 2000);
            </script>
        <% } %>

        <% if(!errorMessage.isEmpty()){ %>
            <div class="error-msg"><%= errorMessage %></div>
        <% } %>

        <form method="post" action="update2.jsp">

            <input type="hidden" name="productId" value="<%= productId %>"/>

            <div class="input-group">
                <label>Product Name</label>
                <input type="text" name="name" value="<%= name %>" required/>
            </div>

            <div class="input-group">
                <label>Category</label>
                <input type="text" name="category" value="<%= category %>" required/>
            </div>

            <div class="form-row">
                <div class="input-group">
                    <label>Price (&#8377;)</label>
                    <input type="number" name="price" value="<%= price %>" step="0.01" min="0" required/>
                </div>
                <div class="input-group">
                    <label>Stock</label>
                    <input type="number" name="stock" value="<%= stock %>" min="0" required/>
                </div>
            </div>

            <div class="input-group">
                <label>Description</label>
                <textarea name="description" rows="4"><%= description %></textarea>
            </div>

            <div class="btn-row">
                <a href="update.jsp" class="cancel-btn">Cancel</a>
                <button type="submit" class="submit-btn">Save Changes</button>
            </div>

        </form>
    </div>

</div>
</body>
</html>