<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String action = request.getParameter("action");
    if(action == null) action = "";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
        );

        /* ── ADD TO CART ── */
        if(action.equals("add")){
            String productId = request.getParameter("product_id");
            if(productId != null && !productId.isEmpty()){
                ps = conn.prepareStatement(
                    "SELECT cart_id, quantity FROM cart WHERE product_id = ?"
                );
                ps.setInt(1, Integer.parseInt(productId));
                rs = ps.executeQuery();

                if(rs.next()){
                    int cartId = rs.getInt("cart_id");
                    int newQty = rs.getInt("quantity") + 1;
                    ps = conn.prepareStatement(
                        "UPDATE cart SET quantity = ? WHERE cart_id = ?"
                    );
                    ps.setInt(1, newQty);
                    ps.setInt(2, cartId);
                    ps.executeUpdate();
                } else {
                    ps = conn.prepareStatement(
                        "SELECT name, price FROM product WHERE product_id = ?"
                    );
                    ps.setInt(1, Integer.parseInt(productId));
                    rs = ps.executeQuery();
                    if(rs.next()){
                        String pname  = rs.getString("name");
                        double pprice = rs.getDouble("price");
                        ps = conn.prepareStatement(
                            "INSERT INTO cart (product_id, product_name, price, quantity) VALUES (?, ?, ?, 1)"
                        );
                        ps.setInt(1, Integer.parseInt(productId));
                        ps.setString(2, pname);
                        ps.setDouble(3, pprice);
                        ps.executeUpdate();
                    }
                }

                /* Redirect back to where user came from */
                String returnTo = request.getParameter("returnTo");
                if(returnTo == null || returnTo.isEmpty()) returnTo = "product.jsp";
                response.sendRedirect(returnTo);
                return;
            }

        /* ── REMOVE ONE ITEM ── */
        } else if(action.equals("remove")){
            String cartId = request.getParameter("cart_id");
            if(cartId != null && !cartId.isEmpty()){
                ps = conn.prepareStatement("DELETE FROM cart WHERE cart_id = ?");
                ps.setInt(1, Integer.parseInt(cartId));
                ps.executeUpdate();
            }
            response.sendRedirect("cart.jsp");
            return;

        /* ── CLEAR ALL ── */
        } else if(action.equals("clear")){
            ps = conn.prepareStatement("DELETE FROM cart");
            ps.executeUpdate();
            response.sendRedirect("cart.jsp");
            return;

        /* ── UPDATE QUANTITY ── */
        } else if(action.equals("updateQty")){
            String cartId = request.getParameter("cart_id");
            String qty    = request.getParameter("quantity");
            if(cartId != null && qty != null){
                int newQty = Integer.parseInt(qty);
                if(newQty <= 0){
                    ps = conn.prepareStatement("DELETE FROM cart WHERE cart_id = ?");
                    ps.setInt(1, Integer.parseInt(cartId));
                } else {
                    ps = conn.prepareStatement(
                        "UPDATE cart SET quantity = ? WHERE cart_id = ?"
                    );
                    ps.setInt(1, newQty);
                    ps.setInt(2, Integer.parseInt(cartId));
                }
                ps.executeUpdate();
            }
            response.sendRedirect("cart.jsp");
            return;
        }

    } catch(Exception e){
        /* silently continue to display page */
    } finally {
        if(rs   != null) try { rs.close();   } catch(SQLException ignored){}
        if(ps   != null) try { ps.close();   } catch(SQLException ignored){}
        if(conn != null) try { conn.close(); } catch(SQLException ignored){}
    }

    /* ── RESET FOR DISPLAY QUERY ── */
    double grandTotal = 0;
    conn = null; ps = null; rs = null;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>Cart &#8211; Basement 8</title>
    <link rel="stylesheet" href="css/cart.css">
</head>
<body>
<div class="overlay">

    <!-- HEADER -->
    <div class="page-header">
        <a href="dash.jsp" class="back-btn">&#8592; Dashboard</a>
        <h1>&#128722; Cart</h1>
        <a href="cart.jsp?action=clear"
           class="clear-btn"
           onclick="return confirm('Clear all items from cart?')">
            &#128465; Clear All
        </a>
    </div>

    <!-- CART TABLE -->
    <div class="cart-card">
    <%
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
            );

            ps = conn.prepareStatement("SELECT * FROM cart ORDER BY cart_id ASC");
            rs = ps.executeQuery();

            boolean hasItems = false;
    %>
        <table>
            <thead>
                <tr>
                    <th>Product</th>
                    <th>Price (&#8377;)</th>
                    <th>Quantity</th>
                    <th>Total (&#8377;)</th>
                    <th>Remove</th>
                </tr>
            </thead>
            <tbody>
            <%
                while(rs.next()){
                    hasItems      = true;
                    int    cid    = rs.getInt("cart_id");
                    String cname  = rs.getString("product_name");
                    double cprice = rs.getDouble("price");
                    int    cqty   = rs.getInt("quantity");
                    double ctotal = cprice * cqty;
                    grandTotal   += ctotal;
            %>
                <tr>
                    <td class="product-name-cell"><%= cname %></td>
                    <td>&#8377;<%= String.format("%.2f", cprice) %></td>
                    <td>
                        <div class="qty-control">
                            <a href="cart.jsp?action=updateQty&cart_id=<%= cid %>&quantity=<%= cqty - 1 %>"
                               class="qty-btn">&#8722;</a>
                            <span class="qty-value"><%= cqty %></span>
                            <a href="cart.jsp?action=updateQty&cart_id=<%= cid %>&quantity=<%= cqty + 1 %>"
                               class="qty-btn">&#43;</a>
                        </div>
                    </td>
                    <td class="total-cell">&#8377;<%= String.format("%.2f", ctotal) %></td>
                    <td>
                        <a href="cart.jsp?action=remove&cart_id=<%= cid %>"
                           class="remove-btn"
                           onclick="return confirm('Remove this item?')">&#10005;</a>
                    </td>
                </tr>
            <%
                }

                if(!hasItems){
            %>
                <tr>
                    <td colspan="5" class="empty-cart">
                        Your cart is empty. Go to
                        <a href="dash.jsp">Dashboard</a> to add items.
                    </td>
                </tr>
            <%
                }
            %>
            </tbody>
        </table>
    <%
        } catch(Exception e){ %>
            <div class="error-msg">Database error: <%= e.getMessage() %></div>
        <% } finally {
            if(rs   != null) try { rs.close();   } catch(SQLException ignored){}
            if(ps   != null) try { ps.close();   } catch(SQLException ignored){}
            if(conn != null) try { conn.close(); } catch(SQLException ignored){}
        }
    %>
    </div>

    <!-- GRAND TOTAL + BILLING -->
    <div class="cart-footer">
        <div class="grand-total">
            Grand Total: <span>&#8377;<%= String.format("%.2f", grandTotal) %></span>
        </div>
        <a href="bill.jsp?fromCart=true" class="billing-btn">&#9635; Proceed to Billing</a>
    </div>

</div>
</body>
</html>
