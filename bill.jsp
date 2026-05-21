<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>

<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String successMessage = "";
    String errorMessage   = "";
    boolean billGenerated = false;
    int     generatedBillId = 0;
    double  generatedTotal  = 0;
    String  generatedCustomer = "";
    List<Map<String,Object>> receiptItems = new ArrayList<>();

    List<Map<String,Object>> billItems =
        (List<Map<String,Object>>) session.getAttribute("billItems");
    if(billItems == null) billItems = new ArrayList<>();

    String savedCustomer = (String) session.getAttribute("customerName");
    if(savedCustomer == null) savedCustomer = "";

    Connection conn = null;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/inventory","fighter","wxMAX"
        );

        /* ── PRE-FILL FROM CART ── */
        String fromCart = request.getParameter("fromCart");
        if("true".equals(fromCart) && billItems.isEmpty()){
            PreparedStatement cartPs = conn.prepareStatement(
                "SELECT c.product_id, c.product_name, c.price, c.quantity, p.stock " +
                "FROM cart c JOIN product p ON c.product_id = p.product_id " +
                "ORDER BY c.cart_id ASC"
            );
            ResultSet cartRs = cartPs.executeQuery();
            while(cartRs.next()){
                int    pid      = cartRs.getInt("product_id");
                String pname    = cartRs.getString("product_name");
                double pprice   = cartRs.getDouble("price");
                int    pqty     = cartRs.getInt("quantity");
                int    pstock   = cartRs.getInt("stock");

                /* Clamp quantity to available stock */
                if(pqty > pstock) pqty = pstock;
                if(pqty <= 0) continue;

                Map<String,Object> item = new HashMap<>();
                item.put("product_id", pid);
                item.put("name",       pname);
                item.put("price",      pprice);
                item.put("quantity",   pqty);
                item.put("total",      pprice * pqty);
                billItems.add(item);
            }
            session.setAttribute("billItems", billItems);
            if(!billItems.isEmpty()){
                successMessage = "Cart items loaded into bill. Set a customer name and generate.";
            } else {
                errorMessage = "Cart is empty or all items are out of stock.";
            }
        }

        String action = request.getParameter("action");

        /* ── SAVE CUSTOMER NAME ── */
        String customerParam = request.getParameter("customerName");
        if(customerParam != null && !customerParam.trim().isEmpty()){
            savedCustomer = customerParam.trim();
            session.setAttribute("customerName", savedCustomer);
        }

        /* ── ADD PRODUCT ── */
        if("add".equals(action)){
            if(savedCustomer.isEmpty()){
                errorMessage = "Please enter customer name before adding products.";
            } else {
                String pidParam = request.getParameter("productId");
                String qtyParam = request.getParameter("quantity");

                if(pidParam == null || pidParam.isEmpty()){
                    errorMessage = "Please select a product.";
                } else {
                    int productId = Integer.parseInt(pidParam);
                    int quantity  = Integer.parseInt(qtyParam);

                    PreparedStatement ps = conn.prepareStatement(
                        "SELECT * FROM product WHERE product_id=?"
                    );
                    ps.setInt(1, productId);
                    ResultSet rs = ps.executeQuery();

                    if(rs.next()){
                        int stock = rs.getInt("stock");
                        if(quantity <= 0){
                            errorMessage = "Quantity must be at least 1.";
                        } else if(quantity > stock){
                            errorMessage = "Quantity exceeds available stock (" + stock + " left).";
                        } else {
                            boolean exists = false;
                            for(Map<String,Object> item : billItems){
                                if((Integer)item.get("product_id") == productId){
                                    int newQty = (Integer)item.get("quantity") + quantity;
                                    if(newQty > stock){
                                        errorMessage = "Total quantity exceeds stock (" + stock + " left).";
                                    } else {
                                        item.put("quantity", newQty);
                                        double pr = (Double)item.get("price");
                                        item.put("total", pr * newQty);
                                        successMessage = "Quantity updated.";
                                    }
                                    exists = true;
                                    break;
                                }
                            }
                            if(!exists){
                                Map<String,Object> item = new HashMap<>();
                                item.put("product_id", rs.getInt("product_id"));
                                item.put("name",       rs.getString("name"));
                                item.put("price",      rs.getDouble("price"));
                                item.put("quantity",   quantity);
                                item.put("total",      rs.getDouble("price") * quantity);
                                billItems.add(item);
                                successMessage = "Product added to bill.";
                            }
                            session.setAttribute("billItems", billItems);
                        }
                    }
                }
            }
        }

        /* ── REMOVE ITEM ── */
        if(request.getParameter("remove") != null){
            int index = Integer.parseInt(request.getParameter("remove"));
            if(index >= 0 && index < billItems.size()){
                billItems.remove(index);
                session.setAttribute("billItems", billItems);
                successMessage = "Item removed.";
            }
        }

        /* ── CLEAR BILL ── */
        if("clear".equals(action)){
            session.removeAttribute("billItems");
            session.removeAttribute("customerName");
            billItems     = new ArrayList<>();
            savedCustomer = "";
            successMessage = "Bill cleared.";
        }

        /* ── GENERATE BILL ── */
        if("generate".equals(action)){
            if(savedCustomer.isEmpty()){
                errorMessage = "Customer name is required to generate a bill.";
            } else if(billItems.isEmpty()){
                errorMessage = "Add at least one product before generating a bill.";
            } else {
                double grandTotal = 0;
                for(Map<String,Object> item : billItems){
                    grandTotal += (Double)item.get("total");
                }

                PreparedStatement billPs = conn.prepareStatement(
                    "INSERT INTO bills(customer_name, total_amount) VALUES(?, ?)",
                    Statement.RETURN_GENERATED_KEYS
                );
                billPs.setString(1, savedCustomer);
                billPs.setDouble(2, grandTotal);
                billPs.executeUpdate();

                ResultSet keys = billPs.getGeneratedKeys();
                if(keys.next()) generatedBillId = keys.getInt(1);

                for(Map<String,Object> item : billItems){
                    PreparedStatement itemPs = conn.prepareStatement(
                        "INSERT INTO billitems(bill_id, product_id, quantity, price) VALUES(?,?,?,?)"
                    );
                    itemPs.setInt(1, generatedBillId);
                    itemPs.setInt(2, (Integer)item.get("product_id"));
                    itemPs.setInt(3, (Integer)item.get("quantity"));
                    itemPs.setDouble(4, (Double)item.get("price"));
                    itemPs.executeUpdate();

                    PreparedStatement stockPs = conn.prepareStatement(
                        "UPDATE product SET stock = stock - ? WHERE product_id=?"
                    );
                    stockPs.setInt(1, (Integer)item.get("quantity"));
                    stockPs.setInt(2, (Integer)item.get("product_id"));
                    stockPs.executeUpdate();
                }

                /* ── CLEAR CART AFTER SUCCESSFUL BILL ── */
                PreparedStatement clearCart = conn.prepareStatement("DELETE FROM cart");
                clearCart.executeUpdate();

                receiptItems      = new ArrayList<>(billItems);
                generatedTotal    = grandTotal;
                generatedCustomer = savedCustomer;
                billGenerated     = true;

                session.removeAttribute("billItems");
                session.removeAttribute("customerName");
                billItems     = new ArrayList<>();
                savedCustomer = "";
            }
        }

    } catch(Exception e){
        errorMessage = "Error: " + e.getMessage();
    } finally {
        if(conn != null) try{ conn.close(); }catch(Exception ignored){}
    }

    /* ── LOAD PRODUCTS FOR DROPDOWN ── */
    List<Map<String,Object>> products = new ArrayList<>();
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        Connection c2 = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/inventory","fighter","wxMAX"
        );
        PreparedStatement ps2 = c2.prepareStatement(
            "SELECT product_id, name, price, stock FROM product ORDER BY name ASC"
        );
        ResultSet rs2 = ps2.executeQuery();
        while(rs2.next()){
            Map<String,Object> p = new HashMap<>();
            p.put("product_id", rs2.getInt("product_id"));
            p.put("name",       rs2.getString("name"));
            p.put("price",      rs2.getDouble("price"));
            p.put("stock",      rs2.getInt("stock"));
            products.add(p);
        }
        c2.close();
    } catch(Exception e){
        errorMessage = "Could not load products: " + e.getMessage();
    }

    double grandTotal = 0;
    for(Map<String,Object> item : billItems){
        grandTotal += (Double)item.get("total");
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Billing — Basement 8</title>
    <link rel="stylesheet" href="css/bill.css">
</head>
<body>

<div class="overlay">

    <!-- PAGE HEADER -->
    <div class="page-header">
        <h1>Billing</h1>
        <a href="dash.jsp" class="back-btn">&#8592; Dashboard</a>
    </div>

    <% if(!successMessage.isEmpty()){ %>
        <div class="success-msg"><%= successMessage %></div>
    <% } %>
    <% if(!errorMessage.isEmpty()){ %>
        <div class="error-msg"><%= errorMessage %></div>
    <% } %>

    <!-- RECEIPT -->
    <% if(billGenerated){ %>
    <div class="receipt-card">
        <div class="receipt-header">
            <h2 class="receipt-title">Basement 8 Inventory</h2>
            <p class="receipt-sub">Official Bill Receipt</p>
        </div>

        <div class="receipt-meta">
            <div class="meta-row">
                <span class="meta-label">Bill ID</span>
                <span class="meta-value">#<%= generatedBillId %></span>
            </div>
            <div class="meta-row">
                <span class="meta-label">Customer</span>
                <span class="meta-value"><%= generatedCustomer %></span>
            </div>
            <div class="meta-row">
                <span class="meta-label">Date</span>
                <span class="meta-value">
                    <%= new java.text.SimpleDateFormat("dd MMM yyyy, hh:mm a")
                            .format(new java.util.Date()) %>
                </span>
            </div>
            <div class="meta-row">
                <span class="meta-label">Cashier</span>
                <span class="meta-value"><%= session.getAttribute("username") %></span>
            </div>
        </div>

        <div class="receipt-divider"></div>

        <table class="receipt-table">
            <thead>
                <tr>
                    <th>#</th>
                    <th>Product</th>
                    <th>Price</th>
                    <th>Qty</th>
                    <th>Total</th>
                </tr>
            </thead>
            <tbody>
                <% int rn = 1; for(Map<String,Object> item : receiptItems){ %>
                <tr>
                    <td><%= rn++ %></td>
                    <td><%= item.get("name") %></td>
                    <td>&#8377;<%= String.format("%.2f",(Double)item.get("price")) %></td>
                    <td><%= item.get("quantity") %></td>
                    <td>&#8377;<%= String.format("%.2f",(Double)item.get("total")) %></td>
                </tr>
                <% } %>
            </tbody>
        </table>

        <div class="receipt-divider"></div>

        <div class="receipt-total-row">
            <span class="receipt-total-label">Grand Total</span>
            <span class="receipt-total-amount">
                &#8377;<%= String.format("%.2f", generatedTotal) %>
            </span>
        </div>

        <div class="receipt-divider"></div>

        <p class="receipt-footer-text">Thank you for shopping at Basement 8!</p>

        <div class="receipt-actions">
            <a href="bill.jsp" class="submit-btn">+ New Bill</a>
            <a href="dash.jsp" class="cancel-btn">Dashboard</a>
        </div>
    </div>

    <% } else { %>

    <!-- STEP 1 — CUSTOMER NAME -->
    <div class="form-card customer-card">
        <h2 class="section-title">Customer Details</h2>
        <form method="post" action="bill.jsp">
            <input type="hidden" name="action" value="setCustomer">
            <div class="customer-row">
                <div class="input-group">
                    <label for="customerName">Customer Name</label>
                    <input type="text"
                           name="customerName"
                           id="customerName"
                           placeholder="Enter customer name"
                           value="<%= savedCustomer %>"
                           autocomplete="off">
                </div>
                <div class="customer-btn-wrap">
                    <label class="btn-spacer">&nbsp;</label>
                    <button type="submit" class="set-customer-btn">
                        <% if(savedCustomer.isEmpty()){ %>Set Name<% } else { %>Update<% } %>
                    </button>
                </div>
            </div>
        </form>

        <% if(!savedCustomer.isEmpty()){ %>
        <div class="customer-badge">
            <span class="badge-dot"></span>
            Billing for: <strong><%= savedCustomer %></strong>
        </div>
        <% } %>
    </div>

    <!-- STEP 2 — ADD PRODUCT -->
    <div class="form-card">
        <h2 class="section-title">Add Product to Bill</h2>
        <form method="post" action="bill.jsp">
            <input type="hidden" name="action" value="add">
            <input type="hidden" name="customerName" value="<%= savedCustomer %>">

            <div class="form-row">
                <div class="input-group">
                    <label for="productId">Select Product</label>
                    <select name="productId" id="productId" onchange="updatePreview(this)">
                        <option value="">&#8212; Choose a product &#8212;</option>
                        <% for(Map<String,Object> p : products){ %>
                        <option value="<%= p.get("product_id") %>"
                                data-price="<%= p.get("price") %>"
                                data-stock="<%= p.get("stock") %>">
                            <%= p.get("name") %> &nbsp;(Stock: <%= p.get("stock") %>)
                        </option>
                        <% } %>
                    </select>
                </div>
                <div class="input-group">
                    <label for="quantity">Quantity</label>
                    <input type="number" name="quantity" id="quantity"
                           placeholder="Enter qty" min="1" value="1">
                </div>
            </div>

            <div class="price-preview" id="pricePreview"></div>

            <div class="btn-row">
                <button type="submit" class="submit-btn"
                    <% if(savedCustomer.isEmpty()){ %>disabled title="Set customer name first"<% } %>>
                    + Add to Bill
                </button>
            </div>
        </form>
    </div>

    <!-- STEP 3 — BILL TABLE -->
    <div class="form-card">
        <div class="bill-card-header">
            <h2 class="section-title">Current Bill</h2>
            <% if(!billItems.isEmpty()){ %>
            <form method="post" action="bill.jsp" style="display:inline;">
                <input type="hidden" name="action" value="clear">
                <button type="submit" class="clear-btn"
                        onclick="return confirm('Clear the entire bill?')">
                    Clear Bill
                </button>
            </form>
            <% } %>
        </div>

        <% if(billItems.isEmpty()){ %>
            <p class="empty-msg">No items added yet. Select a product above.</p>
        <% } else { %>

        <div class="table-wrapper">
            <table class="bill-table">
                <thead>
                    <tr>
                        <th>#</th>
                        <th>Product</th>
                        <th>Unit Price</th>
                        <th>Qty</th>
                        <th>Total</th>
                        <th>Action</th>
                    </tr>
                </thead>
                <tbody>
                    <% int rowNum = 1;
                       for(int i = 0; i < billItems.size(); i++){
                           Map<String,Object> item = billItems.get(i); %>
                    <tr>
                        <td><%= rowNum++ %></td>
                        <td class="product-name"><%= item.get("name") %></td>
                        <td>&#8377;<%= String.format("%.2f",(Double)item.get("price")) %></td>
                        <td><%= item.get("quantity") %></td>
                        <td class="item-total">
                            &#8377;<%= String.format("%.2f",(Double)item.get("total")) %>
                        </td>
                        <td>
                            <a href="bill.jsp?remove=<%= i %>&customerName=<%= java.net.URLEncoder.encode(savedCustomer,"UTF-8") %>"
                               class="remove-btn"
                               onclick="return confirm('Remove this item?')">
                                Remove
                            </a>
                        </td>
                    </tr>
                    <% } %>
                </tbody>
            </table>
        </div>

        <div class="total-bar">
            <span class="total-label">Grand Total</span>
            <span class="total-amount">&#8377;<%= String.format("%.2f", grandTotal) %></span>
        </div>

        <form method="post" action="bill.jsp">
            <input type="hidden" name="action" value="generate">
            <input type="hidden" name="customerName" value="<%= savedCustomer %>">
            <div class="btn-row">
                <button type="submit" class="generate-btn"
                        onclick="return confirm('Generate bill?')">
                    Generate Bill
                </button>
            </div>
        </form>

        <% } %>
    </div>

    <% } %>

</div>

<script>
function updatePreview(sel){
    var opt     = sel.options[sel.selectedIndex];
    var price   = opt.dataset.price;
    var stock   = opt.dataset.stock;
    var preview = document.getElementById('pricePreview');
    if(price && price !== "undefined"){
        preview.innerHTML =
            '<strong>&#8377;' + parseFloat(price).toFixed(2) +
            '</strong> per unit &nbsp;|&nbsp; Stock available: <strong>' + stock + '</strong>';
        preview.style.display = 'block';
    } else {
        preview.style.display = 'none';
    }
}
</script>

</body>
</html>
