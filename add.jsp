<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String successMessage = "";
    String errorMessage   = "";
    boolean productExists = false;
    String existingId     = "";
    String existingName   = "";

    if("POST".equalsIgnoreCase(request.getMethod())){
        String name        = request.getParameter("name");
        String category    = request.getParameter("category");
        String price       = request.getParameter("price");
        String stock       = request.getParameter("stock");
        String description = request.getParameter("description");

        Connection conn  = null;
        PreparedStatement ps = null;
        ResultSet rs     = null;

        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );

            PreparedStatement checkPs = conn.prepareStatement(
                "SELECT product_id, name FROM product WHERE LOWER(name) = LOWER(?)"
            );
            checkPs.setString(1, name);
            rs = checkPs.executeQuery();

            if(rs.next()){
                productExists = true;
                existingId    = String.valueOf(rs.getInt("product_id"));
                existingName  = rs.getString("name");
            } else {
                ps = conn.prepareStatement(
                    "INSERT INTO product (name, category, price, stock, description) VALUES (?, ?, ?, ?, ?)"
                );
                ps.setString(1, name);
                ps.setString(2, category);
                ps.setDouble(3, Double.parseDouble(price));
                ps.setInt(4, Integer.parseInt(stock));
                ps.setString(5, description);

                int rows = ps.executeUpdate();
                if(rows > 0){
                    successMessage = "Product added successfully! Redirecting...";
                } else {
                    errorMessage = "Something went wrong. Please try again.";
                }
            }

        } catch(Exception e){
            errorMessage = "Database error: " + e.getMessage();
        } finally {
            if(rs != null)   try { rs.close();   } catch(SQLException ignored){}
            if(ps != null)   try { ps.close();   } catch(SQLException ignored){}
            if(conn != null) try { conn.close(); } catch(SQLException ignored){}
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>Add Product – Basement 8</title>
    <link rel="stylesheet" href="css/add.css">
</head>
<body>

<!-- ── MODAL POPUP ── -->
<div class="modal-backdrop" id="existsModal">
    <div class="modal-box">
        <div class="modal-icon">&#9888;</div>
        <h2 class="modal-title">Product Already Exists</h2>
        <p class="modal-msg">
            A product named <span class="modal-name" id="modalProductName"></span>
            is already in the inventory.<br/>
            Do you want to update it instead?
        </p>
        <div class="modal-buttons">
            <a href="#" id="updateLink" class="modal-update-btn">&#9998; Yes, Update It</a>
            <button class="modal-cancel-btn" onclick="closeModal()">No, Go Back</button>
        </div>
    </div>
</div>

<div class="overlay" id="mainContent">

    <div class="page-header">
        <a href="dash.jsp" class="back-btn">&#8592; Back</a>
        <h1>Add Product</h1>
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

        <form method="post" action="add.jsp" id="addForm">

            <div class="input-group">
                <label>Product Name</label>
                <input type="text" name="name" placeholder="Enter product name" required/>
            </div>

            <div class="input-group">
                <label>Category</label>
                <input type="text" name="category" placeholder="Enter category" required/>
            </div>

            <div class="form-row">
                <div class="input-group">
                    <label>Price (&#8377;)</label>
                    <input type="number" name="price" placeholder="0.00" step="0.01" min="0" required/>
                </div>
                <div class="input-group">
                    <label>Stock</label>
                    <input type="number" name="stock" placeholder="0" min="0" required/>
                </div>
            </div>

            <div class="input-group">
                <label>Description</label>
                <textarea name="description" placeholder="Enter product description" rows="4"></textarea>
            </div>

            <div class="btn-row">
                <a href="dash.jsp" class="cancel-btn">Cancel</a>
                <button type="submit" class="submit-btn">Add Product</button>
            </div>

        </form>

    </div>
</div>

<!-- Pass JSP values to JS using hidden spans, no scriptlets inside script tags -->
<span id="dataProductExists" style="display:none"><%= productExists %></span>
<span id="dataExistingId"    style="display:none"><%= existingId %></span>
<span id="dataExistingName"  style="display:none"><%= existingName %></span>

<script>
    var exists      = document.getElementById('dataProductExists').innerText.trim();
    var existingId  = document.getElementById('dataExistingId').innerText.trim();
    var existingName = document.getElementById('dataExistingName').innerText.trim();

    if(exists === 'true'){
        document.getElementById('modalProductName').innerText = '"' + existingName + '"';
        document.getElementById('updateLink').href = 'update2.jsp?id=' + existingId;
        document.getElementById('existsModal').style.display = 'flex';
        document.getElementById('mainContent').classList.add('blurred');
    } else {
        document.getElementById('existsModal').style.display = 'none';
    }

    function closeModal(){
        document.getElementById('existsModal').style.display = 'none';
        document.getElementById('mainContent').classList.remove('blurred');
        document.getElementById('addForm').reset();
    }
</script>

</body>
</html>