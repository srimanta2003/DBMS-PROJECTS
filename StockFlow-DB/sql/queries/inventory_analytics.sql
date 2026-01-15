-- ============================================================================
-- StockFlow DB - Advanced Analytics Queries
-- Version: 1.0.0
-- Purpose: Complex queries for business intelligence and reporting
-- ============================================================================

USE stockflow_db;

-- ============================================================================
-- 1. INVENTORY ANALYTICS QUERIES
-- ============================================================================

-- 1.1 Products Approaching Reorder Level
SELECT 
    p.product_id,
    p.product_name,
    p.sku,
    c.category_name,
    SUM(i.quantity_on_hand) AS total_stock,
    p.reorder_level,
    ROUND(((p.reorder_level - SUM(i.quantity_on_hand)) / p.reorder_level * 100), 2) AS percent_below_reorder,
    s.supplier_name,
    s.lead_time_days,
    ROUND(p.cost_price * p.reorder_quantity, 2) AS estimated_reorder_cost,
    CURRENT_DATE + INTERVAL s.lead_time_days DAY AS estimated_arrival_date
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name, p.sku, c.category_name, p.reorder_level,
         p.reorder_quantity, p.cost_price, s.supplier_name, s.lead_time_days
HAVING SUM(i.quantity_on_hand) <= (p.reorder_level * 1.5)
ORDER BY percent_below_reorder DESC;

-- 1.2 Inventory Turnover by Product
SELECT 
    p.product_id,
    p.product_name,
    p.sku,
    c.category_name,
    SUM(CASE WHEN o.order_type = 'SALES' THEN oi.quantity_ordered ELSE 0 END) AS annual_sales_qty,
    SUM(i.quantity_on_hand) AS avg_inventory,
    CASE 
        WHEN SUM(i.quantity_on_hand) = 0 THEN 0
        ELSE ROUND(SUM(CASE WHEN o.order_type = 'SALES' THEN oi.quantity_ordered ELSE 0 END) / 
                   SUM(i.quantity_on_hand), 2)
    END AS turnover_ratio,
    ROUND(365 / NULLIF(CASE 
        WHEN SUM(i.quantity_on_hand) = 0 THEN 0
        ELSE SUM(CASE WHEN o.order_type = 'SALES' THEN oi.quantity_ordered ELSE 0 END) / 
             SUM(i.quantity_on_hand)
    END, 0), 0) AS days_in_inventory,
    ROUND(SUM(i.quantity_on_hand * p.cost_price), 2) AS total_inventory_cost
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_date >= DATE_SUB(CURDATE(), INTERVAL 365 DAY)
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name, p.sku, c.category_name
ORDER BY turnover_ratio DESC;

-- 1.3 Dead Stock Analysis
SELECT 
    p.product_id,
    p.product_name,
    p.sku,
    SUM(i.quantity_on_hand) AS total_quantity,
    MAX(sm.movement_date) AS last_movement,
    DATEDIFF(CURDATE(), MAX(sm.movement_date)) AS days_since_movement,
    ROUND(SUM(i.quantity_on_hand) * p.cost_price, 2) AS tied_up_capital,
    CASE 
        WHEN DATEDIFF(CURDATE(), MAX(sm.movement_date)) > 365 THEN 'CRITICAL'
        WHEN DATEDIFF(CURDATE(), MAX(sm.movement_date)) > 180 THEN 'HIGH'
        WHEN DATEDIFF(CURDATE(), MAX(sm.movement_date)) > 90 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS risk_level
FROM inventory i
JOIN products p ON i.product_id = p.product_id
LEFT JOIN stock_movements sm ON i.product_id = sm.product_id
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name, p.sku
HAVING days_since_movement > 30 OR MAX(sm.movement_date) IS NULL
ORDER BY days_since_movement DESC;

-- ============================================================================
-- 2. SALES & REVENUE ANALYTICS
-- ============================================================================

-- 2.1 Revenue by Category and Month
SELECT 
    YEAR(o.order_date) AS year,
    MONTH(o.order_date) AS month,
    MONTHNAME(o.order_date) AS month_name,
    c.category_name,
    COUNT(DISTINCT o.order_id) AS num_orders,
    SUM(oi.quantity_ordered) AS units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue,
    ROUND(AVG(oi.line_total), 2) AS avg_order_value,
    ROUND(SUM(oi.quantity_ordered * p.cost_price), 2) AS cost_of_goods,
    ROUND(SUM(oi.line_total) - SUM(oi.quantity_ordered * p.cost_price), 2) AS gross_profit,
    ROUND((SUM(oi.line_total) - SUM(oi.quantity_ordered * p.cost_price)) / SUM(oi.line_total) * 100, 2) AS profit_margin_pct
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
WHERE o.order_type = 'SALES' AND o.order_status != 'CANCELLED'
GROUP BY YEAR(o.order_date), MONTH(o.order_date), MONTHNAME(o.order_date), c.category_name
ORDER BY year DESC, month DESC, total_revenue DESC;

-- 2.2 Top 10 Best-Selling Products
SELECT 
    p.product_id,
    p.product_name,
    p.sku,
    c.category_name,
    COUNT(DISTINCT o.order_id) AS num_orders,
    SUM(oi.quantity_ordered) AS total_units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue,
    ROUND(AVG(p.standard_price), 2) AS avg_selling_price,
    ROUND(SUM(oi.quantity_ordered * p.cost_price), 2) AS cost_of_goods_sold,
    ROUND(SUM(oi.line_total) - SUM(oi.quantity_ordered * p.cost_price), 2) AS gross_profit,
    ROUND(SUM(i.quantity_on_hand) * p.standard_price, 2) AS current_inventory_value
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
JOIN orders o ON oi.order_id = o.order_id AND o.order_type = 'SALES'
LEFT JOIN inventory i ON p.product_id = i.product_id
WHERE o.order_status != 'CANCELLED'
GROUP BY p.product_id, p.product_name, p.sku, c.category_name
ORDER BY total_revenue DESC
LIMIT 10;

-- 2.3 Customer Purchase Patterns
SELECT 
    o.customer_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(o.order_total) AS total_spent,
    ROUND(AVG(o.order_total), 2) AS avg_order_value,
    MIN(o.order_date) AS first_order_date,
    MAX(o.order_date) AS last_order_date,
    DATEDIFF(MAX(o.order_date), MIN(o.order_date)) AS customer_lifespan_days,
    COUNT(DISTINCT MONTH(o.order_date)) AS months_as_customer,
    ROUND(SUM(o.order_total) / COUNT(DISTINCT MONTH(o.order_date)), 2) AS avg_monthly_spend,
    CASE 
        WHEN SUM(o.order_total) > 10000 THEN 'PREMIUM'
        WHEN SUM(o.order_total) > 5000 THEN 'GOLD'
        WHEN SUM(o.order_total) > 1000 THEN 'SILVER'
        ELSE 'BRONZE'
    END AS customer_tier
FROM orders o
WHERE o.order_type = 'SALES' AND o.customer_name IS NOT NULL
GROUP BY o.customer_name
ORDER BY total_spent DESC;

-- ============================================================================
-- 3. SUPPLIER PERFORMANCE ANALYTICS
-- ============================================================================

-- 3.1 Supplier Cost Analysis
SELECT 
    s.supplier_id,
    s.supplier_name,
    s.country,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT p.product_id) AS product_count,
    ROUND(SUM(oi.quantity_ordered * oi.unit_price), 2) AS total_purchase_amount,
    ROUND(AVG(oi.unit_price), 2) AS avg_unit_price,
    ROUND(SUM(oi.quantity_ordered), 0) AS total_units_purchased,
    ROUND(MIN(oi.unit_price), 2) AS min_price,
    ROUND(MAX(oi.unit_price), 2) AS max_price,
    s.lead_time_days,
    s.payment_terms,
    ROUND(AVG(DATEDIFF(o.ship_date, o.order_date)), 0) AS avg_fulfillment_days
FROM suppliers s
LEFT JOIN products p ON s.supplier_id = p.supplier_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_type = 'PURCHASE'
WHERE s.is_active = TRUE
GROUP BY s.supplier_id, s.supplier_name, s.country, s.lead_time_days, s.payment_terms
ORDER BY total_purchase_amount DESC;

-- 3.2 Supplier Delivery Performance
SELECT 
    s.supplier_name,
    s.country,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT CASE WHEN o.ship_date <= o.required_date THEN o.order_id END) AS on_time_deliveries,
    ROUND(COUNT(DISTINCT CASE WHEN o.ship_date <= o.required_date THEN o.order_id END) / 
          COUNT(DISTINCT o.order_id) * 100, 2) AS on_time_percentage,
    COUNT(DISTINCT CASE WHEN o.ship_date > o.required_date THEN o.order_id END) AS late_deliveries,
    ROUND(AVG(DATEDIFF(o.ship_date, o.order_date)), 0) AS avg_lead_time,
    ROUND(AVG(DATEDIFF(o.ship_date, o.required_date)), 0) AS avg_days_late,
    s.quality_rating,
    s.rating AS overall_rating
FROM suppliers s
LEFT JOIN orders o ON s.supplier_id = o.supplier_id AND o.order_type = 'PURCHASE' AND o.order_status != 'CANCELLED'
WHERE s.is_active = TRUE AND o.order_id IS NOT NULL
GROUP BY s.supplier_id, s.supplier_name, s.country, s.quality_rating, s.rating
ORDER BY on_time_percentage DESC;

-- ============================================================================
-- 4. WAREHOUSE & LOGISTICS ANALYTICS
-- ============================================================================

-- 4.1 Warehouse Performance Metrics
SELECT 
    w.warehouse_name,
    w.city,
    w.country,
    COUNT(DISTINCT l.location_id) AS total_locations,
    w.total_capacity,
    ROUND(SUM(l.current_usage), 2) AS current_usage,
    ROUND(SUM(l.current_usage) / w.total_capacity * 100, 2) AS utilization_percentage,
    COUNT(DISTINCT i.product_id) AS unique_products,
    SUM(i.quantity_on_hand) AS total_units,
    ROUND(SUM(i.quantity_on_hand * p.standard_price), 2) AS inventory_value,
    COUNT(DISTINCT o.order_id) AS orders_processed,
    ROUND(AVG(DATEDIFF(o.ship_date, o.order_date)), 0) AS avg_processing_days
FROM warehouses w
LEFT JOIN locations l ON w.warehouse_id = l.warehouse_id
LEFT JOIN inventory i ON w.warehouse_id = i.warehouse_id
LEFT JOIN products p ON i.product_id = p.product_id
LEFT JOIN orders o ON w.warehouse_id = o.warehouse_id AND o.order_status != 'CANCELLED'
WHERE w.is_active = TRUE
GROUP BY w.warehouse_id, w.warehouse_name, w.city, w.country, w.total_capacity
ORDER BY utilization_percentage DESC;

-- 4.2 Shipment Timeliness Analysis
SELECT 
    w.warehouse_name,
    DATE(o.order_date) AS order_date,
    COUNT(o.order_id) AS orders,
    ROUND(AVG(DATEDIFF(sh.actual_delivery_date, sh.ship_date)), 0) AS avg_delivery_days,
    COUNT(DISTINCT CASE WHEN sh.actual_delivery_date <= sh.estimated_delivery THEN o.order_id END) AS on_time,
    COUNT(DISTINCT CASE WHEN sh.actual_delivery_date > sh.estimated_delivery THEN o.order_id END) AS late,
    ROUND(COUNT(DISTINCT CASE WHEN sh.actual_delivery_date <= sh.estimated_delivery THEN o.order_id END) / 
          COUNT(o.order_id) * 100, 2) AS on_time_percentage
FROM orders o
JOIN warehouses w ON o.warehouse_id = w.warehouse_id
LEFT JOIN shipments sh ON o.order_id = sh.order_id
WHERE o.order_type = 'SALES' AND o.order_status = 'DELIVERED'
GROUP BY w.warehouse_id, w.warehouse_name, DATE(o.order_date)
ORDER BY order_date DESC;

-- ============================================================================
-- 5. FINANCIAL ANALYTICS
-- ============================================================================

-- 5.1 Profitability Analysis by Category
SELECT 
    c.category_name,
    COUNT(DISTINCT p.product_id) AS num_products,
    SUM(oi.quantity_ordered) AS units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue,
    ROUND(SUM(oi.quantity_ordered * p.cost_price), 2) AS cost_of_goods_sold,
    ROUND(SUM(oi.line_total) - SUM(oi.quantity_ordered * p.cost_price), 2) AS gross_profit,
    ROUND((SUM(oi.line_total) - SUM(oi.quantity_ordered * p.cost_price)) / SUM(oi.line_total) * 100, 2) AS profit_margin_pct,
    ROUND(SUM(i.quantity_on_hand * p.cost_price), 2) AS inventory_investment,
    ROUND(SUM(i.quantity_on_hand * p.standard_price), 2) AS inventory_retail_value
FROM categories c
JOIN products p ON c.category_id = p.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_type = 'SALES'
LEFT JOIN inventory i ON p.product_id = i.product_id
WHERE c.is_active = TRUE
GROUP BY c.category_id, c.category_name
ORDER BY gross_profit DESC;

-- 5.2 Inventory Investment Analysis
SELECT 
    'Current Inventory' AS category,
    ROUND(SUM(i.quantity_on_hand * p.cost_price), 2) AS total_investment,
    COUNT(DISTINCT i.product_id) AS unique_products,
    SUM(i.quantity_on_hand) AS total_units,
    ROUND(AVG(i.quantity_on_hand * p.cost_price), 2) AS avg_per_product,
    ROUND(SUM(i.quantity_on_hand * (p.standard_price - p.cost_price)), 2) AS potential_profit_if_sold
FROM inventory i
JOIN products p ON i.product_id = p.product_id

UNION ALL

SELECT 
    'Reserved Stock',
    ROUND(SUM(i.quantity_reserved * p.cost_price), 2),
    COUNT(DISTINCT i.product_id),
    SUM(i.quantity_reserved),
    ROUND(AVG(i.quantity_reserved * p.cost_price), 2),
    ROUND(SUM(i.quantity_reserved * (p.standard_price - p.cost_price)), 2)
FROM inventory i
JOIN products p ON i.product_id = p.product_id

UNION ALL

SELECT 
    'Damaged Stock',
    ROUND(SUM(i.quantity_damaged * p.cost_price), 2),
    COUNT(DISTINCT i.product_id),
    SUM(i.quantity_damaged),
    ROUND(AVG(i.quantity_damaged * p.cost_price), 2),
    0
FROM inventory i
JOIN products p ON i.product_id = p.product_id;

-- ============================================================================
-- 6. OPERATIONAL ANALYTICS
-- ============================================================================

-- 6.1 Order Processing Efficiency
SELECT 
    DATE(o.order_date) AS order_date,
    o.order_type,
    COUNT(o.order_id) AS total_orders,
    ROUND(AVG(DATEDIFF(o.ship_date, o.order_date)), 0) AS avg_processing_time,
    MIN(DATEDIFF(o.ship_date, o.order_date)) AS fastest_processing,
    MAX(DATEDIFF(o.ship_date, o.order_date)) AS slowest_processing,
    COUNT(DISTINCT CASE WHEN o.order_status = 'DELIVERED' THEN o.order_id END) AS completed_orders,
    COUNT(DISTINCT CASE WHEN o.order_status = 'CANCELLED' THEN o.order_id END) AS cancelled_orders,
    ROUND(SUM(o.order_total), 2) AS total_order_value
FROM orders o
GROUP BY DATE(o.order_date), o.order_type
ORDER BY order_date DESC;

-- 6.2 Stock Movement Analysis
SELECT 
    DATE(sm.movement_date) AS movement_date,
    sm.movement_type,
    COUNT(sm.movement_id) AS movement_count,
    SUM(sm.quantity_moved) AS total_quantity_moved,
    COUNT(DISTINCT sm.product_id) AS products_involved,
    COUNT(DISTINCT sm.employee_id) AS staff_involved,
    ROUND(AVG(sm.quantity_moved), 0) AS avg_movement_size
FROM stock_movements sm
GROUP BY DATE(sm.movement_date), sm.movement_type
ORDER BY movement_date DESC;

-- ============================================================================
-- 7. COMPLIANCE & DATA QUALITY
-- ============================================================================

-- 7.1 Audit Trail Analysis
SELECT 
    DATE(al.timestamp) AS audit_date,
    al.action_type,
    COUNT(al.audit_id) AS total_actions,
    COUNT(DISTINCT al.user_id) AS users_involved,
    COUNT(DISTINCT al.table_name) AS tables_affected,
    COUNT(CASE WHEN al.status = 'SUCCESS' THEN 1 END) AS successful,
    COUNT(CASE WHEN al.status = 'FAILED' THEN 1 END) AS failed,
    ROUND(COUNT(CASE WHEN al.status = 'SUCCESS' THEN 1 END) / COUNT(al.audit_id) * 100, 2) AS success_rate
FROM audit_logs al
GROUP BY DATE(al.timestamp), al.action_type
ORDER BY audit_date DESC;

COMMIT;
