<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>

<%
    if(session.getAttribute("username") == null){
        response.sendRedirect("login.jsp");
        return;
    }

    String errorMessage = "";

    /* ── LOAD ALL BILLS WITH THEIR ITEMS ── */
    /* Structure:
       bills      → bill_id, customer_name, total_amount
       billitems  → bill_id, product_id, quantity, price
       product    → product_id, name
    */
    List<Map<String,Object>> bills = new ArrayList<>();
    double grandSalesTotal = 0;
    int    totalBillCount  = 0;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        Connection conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/inventory", "fighter", "wxMAX"
        );

        /* Load all bills */
        PreparedStatement billPs = conn.prepareStatement(
            "SELECT bill_id, customer_name, total_amount FROM bills ORDER BY bill_id DESC"
        );
        ResultSet billRs = billPs.executeQuery();

        while(billRs.next()){
            Map<String,Object> bill = new LinkedHashMap<>();
            bill.put("bill_id",       billRs.getInt("bill_id"));
            bill.put("customer_name", billRs.getString("customer_name"));
            bill.put("total_amount",  billRs.getDouble("total_amount"));

            /* Load items for this bill */
            PreparedStatement itemPs = conn.prepareStatement(
                "SELECT bi.product_id, bi.quantity, bi.price, p.name " +
                "FROM billitems bi " +
                "JOIN product p ON bi.product_id = p.product_id " +
                "WHERE bi.bill_id = ?"
            );
            itemPs.setInt(1, billRs.getInt("bill_id"));
            ResultSet itemRs = itemPs.executeQuery();

            List<Map<String,Object>> items = new ArrayList<>();
            while(itemRs.next()){
                Map<String,Object> item = new LinkedHashMap<>();
                item.put("name",       itemRs.getString("name"));
                item.put("price",      itemRs.getDouble("price"));
                item.put("quantity",   itemRs.getInt("quantity"));
                item.put("total",      itemRs.getDouble("price") * itemRs.getInt("quantity"));
                items.add(item);
            }
            bill.put("items", items);
            bills.add(bill);

            grandSalesTotal += billRs.getDouble("total_amount");
            totalBillCount++;
        }

        conn.close();

    } catch(Exception e){
        errorMessage = "Error loading sales data: " + e.getMessage();
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sales — Basement 8</title>
    <link rel="stylesheet" href="css/product.css">
    <style>
        /* ── SALES SUMMARY CARDS ── */
        .summary-row {
            width: 100%;
            max-width: 1100px;
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 20px;
        }

        .summary-card {
            background: rgba(28, 14, 18, 0.88);
            border: 1px solid rgba(160, 50, 65, 0.35);
            border-radius: 16px;
            padding: 24px 30px;
            position: relative;
            overflow: hidden;
            box-shadow: 0 8px 30px rgba(0,0,0,0.5);
        }

        .summary-card::before {
            content: '';
            display: block;
            height: 3px;
            background: linear-gradient(90deg, transparent, #8b1e2e, #c0404f, #8b1e2e, transparent);
            position: absolute;
            top: 0; left: 0; right: 0;
        }

        .summary-label {
            font-size: 12px;
            font-weight: 500;
            color: #9a7880;
            letter-spacing: 2px;
            text-transform: uppercase;
            margin-bottom: 10px;
        }

        .summary-value {
            font-size: 32px;
            font-weight: 700;
            color: #f0c8cc;
            text-shadow: 0 0 14px rgba(200, 80, 95, 0.4);
            letter-spacing: 1px;
        }

        /* ── BILLS ACCORDION WRAPPER ── */
        .bills-wrapper {
            width: 100%;
            max-width: 1100px;
            display: flex;
            flex-direction: column;
            gap: 12px;
        }

        /* ── BILL ROW (accordion trigger) ── */
        .bill-row {
            background: rgba(28, 14, 18, 0.88);
            border: 1px solid rgba(160, 50, 65, 0.3);
            border-radius: 14px;
            overflow: hidden;
            box-shadow: 0 6px 24px rgba(0,0,0,0.45);
            transition: border-color 0.25s ease;
            position: relative;
        }

        .bill-row::before {
            content: '';
            display: block;
            height: 3px;
            background: linear-gradient(90deg, transparent, #8b1e2e, #c0404f, #8b1e2e, transparent);
            position: absolute;
            top: 0; left: 0; right: 0;
        }

        .bill-row.open {
            border-color: rgba(200, 60, 80, 0.45);
        }

        /* ── BILL HEADER ── */
        .bill-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: 18px 24px 18px 24px;
            cursor: pointer;
            user-select: none;
            margin-top: 3px;
        }

        .bill-header:hover {
            background: rgba(139, 30, 46, 0.1);
        }

        .bill-header-left {
            display: flex;
            align-items: center;
            gap: 20px;
        }

        .bill-id-badge {
            font-size: 12px;
            font-weight: 600;
            color: #d87880;
            background: rgba(139, 30, 46, 0.2);
            border: 1px solid rgba(160, 50, 65, 0.35);
            border-radius: 6px;
            padding: 4px 12px;
            letter-spacing: 1px;
            white-space: nowrap;
        }

        .bill-customer {
            font-size: 16px;
            font-weight: 600;
            color: #f0c8cc;
            letter-spacing: 0.5px;
        }

        .bill-item-count {
            font-size: 12px;
            color: #9a7880;
            letter-spacing: 0.5px;
        }

        .bill-header-right {
            display: flex;
            align-items: center;
            gap: 20px;
        }

        .bill-total {
            font-size: 20px;
            font-weight: 700;
            color: #f0c8cc;
            text-shadow: 0 0 10px rgba(200, 80, 95, 0.3);
        }

        .chevron {
            font-size: 16px;
            color: #9a7880;
            transition: transform 0.3s ease;
            display: inline-block;
        }

        .bill-row.open .chevron {
            transform: rotate(180deg);
        }

        /* ── EXPANDED ITEMS ── */
        .bill-items {
            display: none;
            border-top: 1px solid rgba(160, 50, 65, 0.2);
            padding: 0 24px 20px;
        }

        .bill-row.open .bill-items {
            display: block;
        }

        .items-table {
            width: 100%;
            border-collapse: collapse;
            font-size: 13px;
            margin-top: 16px;
        }

        .items-table thead tr {
            background: rgba(139, 30, 46, 0.2);
        }

        .items-table th {
            padding: 10px 14px;
            text-align: left;
            font-size: 11px;
            font-weight: 600;
            color: #d87880;
            letter-spacing: 1.5px;
            text-transform: uppercase;
            border-bottom: 1px solid rgba(160, 50, 65, 0.25);
        }

        .items-table td {
            padding: 11px 14px;
            color: #e8d8da;
            border-bottom: 1px solid rgba(160, 50, 65, 0.1);
        }

        .items-table tbody tr:last-child td {
            border-bottom: none;
        }

        .items-table tbody tr:hover {
            background: rgba(139, 30, 46, 0.1);
        }

        /* ── NO BILLS ── */
        .no-bills {
            width: 100%;
            max-width: 1100px;
            text-align: center;
            color: #9a7880;
            font-size: 15px;
            padding: 60px 20px;
            border: 1px dashed rgba(160, 50, 65, 0.3);
            border-radius: 18px;
            background: rgba(28, 14, 18, 0.5);
        }

        /* ── RESPONSIVE ── */
        @media (max-width: 768px) {
            .summary-row {
                grid-template-columns: 1fr;
            }
            .bill-customer {
                font-size: 14px;
            }
            .bill-total {
                font-size: 16px;
            }
            .bill-header {
                padding: 14px 16px;
            }
            .bill-items {
                padding: 0 16px 16px;
            }
            .bill-header-left {
                gap: 12px;
            }
            .bill-item-count {
                display: none;
            }
        }
    </style>
</head>
<body>

<div class="overlay">

    <!-- PAGE HEADER -->
    <div class="page-header">
        <h1>Sales</h1>
        <a href="dash.jsp" class="back-btn">&#8592; Dashboard</a>
    </div>

    <% if(!errorMessage.isEmpty()){ %>
        <div class="error-msg"><%= errorMessage %></div>
    <% } %>

    <!-- SUMMARY CARDS -->
    <div class="summary-row">
        <div class="summary-card">
            <div class="summary-label">Total Bills</div>
            <div class="summary-value"><%= totalBillCount %></div>
        </div>
        <div class="summary-card">
            <div class="summary-label">Total Revenue</div>
            <div class="summary-value">&#8377;<%= String.format("%.2f", grandSalesTotal) %></div>
        </div>
    </div>

    <!-- BILLS LIST -->
    <% if(bills.isEmpty()){ %>
        <div class="no-bills">No sales recorded yet.</div>
    <% } else { %>

    <div class="bills-wrapper">
        <% for(Map<String,Object> bill : bills){
            List<Map<String,Object>> items =
                (List<Map<String,Object>>) bill.get("items");
            int itemCount = items.size();
        %>
        <div class="bill-row" id="bill-<%= bill.get("bill_id") %>">

            <!-- HEADER (click to expand) -->
            <div class="bill-header" data-target="bill-<%= bill.get("bill_id") %>">
                <div class="bill-header-left">
                    <span class="bill-id-badge">#<%= bill.get("bill_id") %></span>
                    <div>
                        <div class="bill-customer"><%= bill.get("customer_name") %></div>
                        <div class="bill-item-count">
                            <%= itemCount %> item<%= itemCount != 1 ? "s" : "" %>
                        </div>
                    </div>
                </div>
                <div class="bill-header-right">
                    <span class="bill-total">
                        &#8377;<%= String.format("%.2f", (Double)bill.get("total_amount")) %>
                    </span>
                    <span class="chevron">&#9660;</span>
                </div>
            </div>

            <!-- EXPANDED ITEMS -->
            <div class="bill-items">
                <% if(items.isEmpty()){ %>
                    <p style="color:#9a7880; font-size:13px; padding:12px 0;">
                        No item details found for this bill.
                    </p>
                <% } else { %>
                <table class="items-table">
                    <thead>
                        <tr>
                            <th>#</th>
                            <th>Product</th>
                            <th>Unit Price</th>
                            <th>Qty</th>
                            <th>Total</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% int rn = 1;
                           for(Map<String,Object> item : items){ %>
                        <tr>
                            <td><%= rn++ %></td>
                            <td><%= item.get("name") %></td>
                            <td>&#8377;<%= String.format("%.2f", (Double)item.get("price")) %></td>
                            <td><%= item.get("quantity") %></td>
                            <td>&#8377;<%= String.format("%.2f", (Double)item.get("total")) %></td>
                        </tr>
                        <% } %>
                    </tbody>
                </table>
                <% } %>
            </div>

        </div>
        <% } %>
    </div>

    <% } %>

</div>

<script>
document.querySelectorAll('.bill-header').forEach(function(header) {
    header.addEventListener('click', function() {
        var id = this.getAttribute('data-target');
        var row = document.getElementById(id);
        if (row) row.classList.toggle('open');
    });
});
</script>

</body>
</html>
