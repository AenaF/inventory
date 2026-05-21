<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String successMessage = "";
    String errorMessage   = "";

    // ── HANDLE DELETE ──
    String deleteId = request.getParameter("deleteId");
    if(deleteId != null && !deleteId.isEmpty()){
        Connection conn = null;
        PreparedStatement ps = null;

        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );

            ps = conn.prepareStatement("DELETE FROM product WHERE product_id = ?");
            ps.setInt(1, Integer.parseInt(deleteId));
            int rows = ps.executeUpdate();

            if(rows > 0){
                successMessage = "Product deleted successfully! Redirecting to dashboard...";
            } else {
                errorMessage = "Delete failed. Product not found.";
            }

        } catch(Exception e){
            errorMessage = "Database error: " + e.getMessage();
        } finally {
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
    <title>Delete Product – Basement 8</title>
    <link rel="stylesheet" href="css/delete.css">
</head>
<body>
<div class="overlay">

    <div class="page-header">
        <a href="dash.jsp" class="back-btn">&#8592; Back</a>
        <h1>Delete Product</h1>
        <div></div>
    </div>

    <!-- SUCCESS MESSAGE -->
    <% if(!successMessage.isEmpty()){ %>
        <div class="success-msg"><%= successMessage %></div>
        <script>
            setTimeout(function(){
                window.location.href = "dash.jsp";
            }, 2000);
        </script>
    <% } %>

    <!-- ERROR MESSAGE -->
    <% if(!errorMessage.isEmpty()){ %>
        <div class="error-msg"><%= errorMessage %></div>
    <% } %>

    <!-- PRODUCT TABLE -->
    <div class="table-card">
        <table>
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Name</th>
                    <th>Stock</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>
            <%
                Connection conn2 = null;
                PreparedStatement ps2 = null;
                ResultSet rs2 = null;

                try {
                    Class.forName("com.mysql.cj.jdbc.Driver");
                    conn2 = DriverManager.getConnection(
                        "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
                    );

                    ps2 = conn2.prepareStatement("SELECT product_id, name, stock FROM product ORDER BY product_id ASC");
                    rs2 = ps2.executeQuery();

                    while(rs2.next()){
                        int pid      = rs2.getInt("product_id");
                        String pname = rs2.getString("name");
                        int pstock   = rs2.getInt("stock");
            %>
                <tr>
                    <td><%= pid %></td>
                    <td><%= pname %></td>
                    <td><%= pstock %></td>
                    <td>
                        <button
                            class="delete-btn"
                            data-id="<%= pid %>"
                            data-name="<%= pname %>"
                            onclick="confirmDelete(this)">
                            Delete
                        </button>
                    </td>
                </tr>
            <%
                    }
                } catch(Exception e){ %>
                    <tr><td colspan="4" class="error-cell">Database error: <%= e.getMessage() %></td></tr>
                <% } finally {
                    if(rs2 != null) try { rs2.close(); } catch(SQLException ignored){}
                    if(ps2 != null) try { ps2.close(); } catch(SQLException ignored){}
                    if(conn2 != null) try { conn2.close(); } catch(SQLException ignored){}
                }
            %>
            </tbody>
        </table>
    </div>

</div>

<!-- CONFIRMATION POPUP -->
<div class="popup-overlay" id="popupOverlay">
    <div class="popup-card">
        <div class="popup-icon">&#9888;</div>
        <h2>Are you sure?</h2>
        <p>You are about to delete <span id="popupProductName"></span>. This action cannot be undone.</p>
        <div class="popup-buttons">
            <button class="popup-cancel" onclick="closePopup()">Cancel</button>
            <form method="get" action="delete.jsp" id="deleteForm">
                <input type="hidden" name="deleteId" id="popupDeleteId"/>
                <button type="submit" class="popup-confirm">Yes, Delete</button>
            </form>
        </div>
    </div>
</div>

<script>
function confirmDelete(btn) {
    var id   = btn.getAttribute("data-id");
    var name = btn.getAttribute("data-name");
    document.getElementById("popupProductName").textContent = '"' + name + '"';
    document.getElementById("popupDeleteId").value = id;
    document.getElementById("popupOverlay").classList.add("active");
}

function closePopup() {
    document.getElementById("popupOverlay").classList.remove("active");
}

document.getElementById("popupOverlay").addEventListener("click", function(e){
    if(e.target === this) closePopup();
});
</script>

</body>
</html>