<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String query     = request.getParameter("query");
    String searchMsg = "";
    boolean doSearch = false;

    // ── HANDLE DELETE ──
    String deleteId = request.getParameter("deleteId");
    if(deleteId != null && !deleteId.isEmpty()){
        Connection dc = null;
        PreparedStatement dp = null;
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            dc = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );
            dp = dc.prepareStatement("DELETE FROM product WHERE product_id = ?");
            dp.setInt(1, Integer.parseInt(deleteId));
            dp.executeUpdate();
        } catch(Exception e){
        } finally {
            if(dp != null) try { dp.close(); } catch(SQLException ignored){}
            if(dc != null) try { dc.close(); } catch(SQLException ignored){}
        }
    }

    if(query == null) query = "";

    if(query.trim().isEmpty()){
        searchMsg = "Please enter a search term to find products.";
    } else {
        doSearch = true;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>Search – Basement 8</title>
    <link rel="stylesheet" href="css/search.css">
</head>
<body>
<div class="overlay">

    <div class="page-header">
        <a href="dash.jsp" class="back-btn">&#8592; Dashboard</a>
        <h1>Search</h1>
        <div></div>
    </div>

    <form action="search.jsp" method="get" class="search-form">
        <input
            type="text"
            name="query"
            value="<%= query %>"
            placeholder="Search by name or category..."
            class="search-input"
        />
        <button type="submit" class="search-btn">Search</button>
    </form>

    <% if(!searchMsg.isEmpty()){ %>
        <div class="info-msg"><%= searchMsg %></div>
    <% } %>

    <% if(doSearch){ %>
        <div class="results-label">
            Results for: <span>"<%= query %>"</span>
        </div>

        <div class="cards-container">
        <%
            Connection conn = null;
            PreparedStatement ps = null;
            ResultSet rs = null;

            try {
                Class.forName("com.mysql.cj.jdbc.Driver");
                conn = DriverManager.getConnection(
                    "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
                );

                String sql = "SELECT * FROM product WHERE name LIKE ? OR category LIKE ? ORDER BY product_id ASC";
                ps = conn.prepareStatement(sql);
                ps.setString(1, "%" + query + "%");
                ps.setString(2, "%" + query + "%");
                rs = ps.executeQuery();

                boolean hasResults = false;

                while(rs.next()){
                    hasResults = true;
                    int    pid    = rs.getInt("product_id");
                    String pname  = rs.getString("name");
                    String pcat   = rs.getString("category");
                    double pprice = rs.getDouble("price");
                    int    pstock = rs.getInt("stock");
                    String pdesc  = rs.getString("description");

                    String stockClass = pstock <= 5  ? "stock-low" :
                                        pstock <= 20 ? "stock-mid" : "stock-ok";
                    String stockLabel = pstock <= 5  ? "Low Stock" :
                                        pstock <= 20 ? "Limited"   : "In Stock";
        %>
            <div class="product-card">
                <div class="card-top">
                    <div class="card-id">#<%= pid %></div>
                    <div class="stock-badge <%= stockClass %>"><%= stockLabel %></div>
                </div>

                <div class="card-name"><%= pname %></div>
                <div class="card-category"><%= pcat %></div>
                <div class="card-desc"><%= pdesc %></div>

                <div class="card-bottom">
                    <div class="card-price">&#8377;<%= String.format("%.2f", pprice) %></div>
                    <div class="card-stock">Stock: <%= pstock %></div>
                </div>

                <div class="card-actions">
                    <a href="cart.jsp?action=add&product_id=<%= pid %>&returnTo=search.jsp%3Fquery=<%= java.net.URLEncoder.encode(query, "UTF-8") %>"
                       class="card-cart-btn">&#128722; Cart</a>
                    <a href="update2.jsp?id=<%= pid %>"
                       class="card-update-btn">&#9998; Update</a>
                    <button
                        class="card-delete-btn"
                        data-id="<%= pid %>"
                        data-name="<%= pname %>"
                        onclick="confirmDelete(this)">
                        &#128465; Delete
                    </button>
                </div>
            </div>
        <%
                }

                if(!hasResults){
        %>
            <div class="no-results">
                No products found matching "<%= query %>". Try a different search term.
            </div>
        <%
                }

            } catch(Exception e){ %>
                <div class="error-msg">Database error: <%= e.getMessage() %></div>
            <% } finally {
                if(rs != null)   try { rs.close();   } catch(SQLException ignored){}
                if(ps != null)   try { ps.close();   } catch(SQLException ignored){}
                if(conn != null) try { conn.close(); } catch(SQLException ignored){}
            }
        %>
        </div>
    <% } %>

</div>

<!-- CONFIRMATION POPUP -->
<div class="popup-overlay" id="popupOverlay">
    <div class="popup-card">
        <div class="popup-icon">&#9888;</div>
        <h2>Are you sure?</h2>
        <p>You are about to delete <span id="popupProductName"></span>. This action cannot be undone.</p>
        <div class="popup-buttons">
            <button class="popup-cancel" onclick="closePopup()">Cancel</button>
            <form method="get" action="search.jsp" id="deleteForm">
                <input type="hidden" name="deleteId" id="popupDeleteId"/>
                <input type="hidden" name="query" value="<%= query %>"/>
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