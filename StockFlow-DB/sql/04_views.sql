-- ============================================================================
-- StockFlow DB - Database Views for Reporting and Analytics
-- Version: 1.0.0
-- Purpose: Pre-built views for easy data access and reporting
-- ============================================================================

USE stockflow_db;

-- ============================================================================
-- INVENTORY VIEWS
-- ============================================================================

-- 1. Inventory Summary View
DROP VIEW IF EXISTS v_inventory_summary;
CREATE VIEW v_inventory_summary AS
SELECT 
    i.inventory_id,
    p.product_id,
    p.product_name,
    p.sku,
    c.category_name,
    s.supplier_name,
    w.warehouse_name,
    l.zone_code,
    l.bin_number,
    i.quantity_on_hand,
    i.quantity_reserved,
    (i.quantity_on_hand - i.quantity_reserved) AS available_quantity,
    i.quantity_damaged,
    p.reorder_level,
    p.reorder_quantity,
    CASE 
        WHEN i.quantity_on_hand = 0 THEN 'OUT_OF_STOCK'
        WHEN i.quantity_on_hand <= p.reorder_level THEN 'CRITICAL'
        WHEN i.quantity_on_hand <= (p.reorder_level * 2) THEN 'LOW'
        ELSE 'OK'
    END AS stock_status,
    p.standard_price,
    (i.quantity_on_hand * p.standard_price) AS total_inventory_value,
    i.last_counted_date,
    i.updated_at
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id
JOIN locations l ON i.location_id = l.location_id
JOIN warehouses w ON i.warehouse_id = w.warehouse_id
WHERE p.is_active = TRUE AND w.is_active = TRUE;

-- 2. Low Stock Alert View
DROP VIEW IF EXISTS v_low_stock_alert;
CREATE VIEW v_low_stock_alert AS
SELECT 
    p.product_id,
    p.product_name,
    p.sku,
    p.reorder_level,
    p.reorder_quantity,
    SUM(i.quantity_on_hand) AS total_on_hand,
    SUM(i.quantity_reserved) AS total_reserved,
    (SUM(i.quantity_on_hand) - SUM(i.quantity_reserved)) AS total_available,
    COUNT(DISTINCT i.location_id) AS locations_with_stock,
    p.supplier_id,
    s.supplier_name,
    s.lead_time_days,
    p.cost_price,
    CEIL((p.reorder_level * p.reorder_quantity) / p.reorder_quantity) * p.cost_price AS estimated_reorder_cost
FROM inventory i
JOIN products p ON i.product_id = p.product_id
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name, p.sku, p.reorder_level, p.reorder_quantity, 
         p.supplier_id, s.supplier_name, s.lead_time_days, p.cost_price
HAVING SUM(i.quantity_on_hand) <= p.reorder_level
ORDER BY total_available ASC;

-- 3. Warehouse Utilization View
DROP VIEW IF EXISTS v_warehouse_utilization;
CREATE VIEW v_warehouse_utilization AS
SELECT 
    w.warehouse_id,
    w.warehouse_name,
    w.city,
    w.country,
    w.total_capacity,
    SUM(l.current_usage) AS total_usage,
    ROUND((SUM(l.current_usage) / w.total_capacity * 100), 2) AS utilization_percentage,
    (w.total_capacity - SUM(l.current_usage)) AS available_capacity,
    COUNT(DISTINCT l.location_id) AS total_locations,
    COUNT(DISTINCT l.zone_code) AS total_zones,
    SUM(i.quantity_on_hand) AS total_items,
    ROUND(SUM(i.quantity_on_hand * p.standard_price), 2) AS total_inventory_value,
    w.is_active,
    w.established_date
FROM warehouses w
LEFT JOIN locations l ON w.warehouse_id = l.warehouse_id
LEFT JOIN inventory i ON l.location_id = i.location_id
LEFT JOIN products p ON i.product_id = p.product_id
WHERE w.is_active = TRUE
GROUP BY w.warehouse_id, w.warehouse_name, w.city, w.country, w.total_capacity, 
         w.is_active, w.established_date;

-- ============================================================================
-- ORDER AND SALES VIEWS
-- ============================================================================

-- 4. Order Summary View
DROP VIEW IF EXISTS v_order_summary;
CREATE VIEW v_order_summary AS
SELECT 
    o.order_id,
    o.order_number,
    o.order_type,
    o.order_date,
    o.required_date,
    o.ship_date,
    DATEDIFF(IFNULL(o.ship_date, CURDATE()), o.order_date) AS days_to_ship,
    CASE 
        WHEN o.order_type = 'PURCHASE' THEN s.supplier_name
        ELSE o.customer_name
    END AS source_destination,
    w.warehouse_name,
    COUNT(oi.order_item_id) AS item_count,
    SUM(oi.quantity_ordered) AS total_quantity,
    o.order_total,
    o.order_status,
    CASE 
        WHEN o.order_status = 'DELIVERED' THEN 'COMPLETED'
        WHEN o.order_status IN ('PENDING', 'CONFIRMED') THEN 'IN_PROCESS'
        WHEN o.order_status = 'CANCELLED' THEN 'FAILED'
        ELSE o.order_status
    END AS order_stage,
    o.created_by,
    e.first_name,
    e.last_name
FROM orders o
LEFT JOIN suppliers s ON o.supplier_id = s.supplier_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
JOIN warehouses w ON o.warehouse_id = w.warehouse_id
LEFT JOIN employees e ON o.created_by = e.employee_id
GROUP BY o.order_id, o.order_number, o.order_type, o.order_date, o.required_date, 
         o.ship_date, s.supplier_name, o.customer_name, w.warehouse_name, 
         o.order_total, o.order_status, o.created_by, e.first_name, e.last_name;

-- 5. Sales Performance View
DROP VIEW IF EXISTS v_sales_performance;
CREATE VIEW v_sales_performance AS
SELECT 
    DATE(o.order_date) AS order_date,
    YEAR(o.order_date) AS year,
    MONTH(o.order_date) AS month,
    QUARTER(o.order_date) AS quarter,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(o.order_total) AS total_revenue,
    SUM(oi.quantity_ordered) AS total_items_sold,
    AVG(o.order_total) AS average_order_value,
    COUNT(DISTINCT o.customer_name) AS unique_customers,
    COUNT(DISTINCT w.warehouse_id) AS warehouses_involved
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN warehouses w ON o.warehouse_id = w.warehouse_id
WHERE o.order_type = 'SALES' AND o.order_status != 'CANCELLED'
GROUP BY DATE(o.order_date), YEAR(o.order_date), MONTH(o.order_date), QUARTER(o.order_date);

-- 6. Product Performance View
DROP VIEW IF EXISTS v_product_performance;
CREATE VIEW v_product_performance AS
SELECT 
    p.product_id,
    p.product_name,
    p.sku,
    c.category_name,
    SUM(CASE WHEN o.order_type = 'SALES' THEN oi.quantity_ordered ELSE 0 END) AS total_sold,
    SUM(CASE WHEN o.order_type = 'PURCHASE' THEN oi.quantity_ordered ELSE 0 END) AS total_purchased,
    COUNT(DISTINCT CASE WHEN o.order_type = 'SALES' THEN o.order_id END) AS sales_orders,
    SUM(CASE WHEN o.order_type = 'SALES' THEN oi.line_total ELSE 0 END) AS total_revenue,
    AVG(p.standard_price) AS average_selling_price,
    AVG(p.cost_price) AS average_cost_price,
    ROUND((AVG(p.standard_price) - AVG(p.cost_price)) / AVG(p.cost_price) * 100, 2) AS profit_margin_pct,
    SUM(i.quantity_on_hand) AS current_stock,
    COUNT(DISTINCT i.warehouse_id) AS warehouses_stocking
FROM products p
LEFT JOIN categories c ON p.category_id = c.category_id
LEFT JOIN inventory i ON p.product_id = i.product_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name, p.sku, c.category_name;

-- ============================================================================
-- SUPPLIER PERFORMANCE VIEWS
-- ============================================================================

-- 7. Supplier Performance View
DROP VIEW IF EXISTS v_supplier_performance;
CREATE VIEW v_supplier_performance AS
SELECT 
    s.supplier_id,
    s.supplier_name,
    s.country,
    s.contact_person,
    s.contact_email,
    s.payment_terms,
    s.lead_time_days,
    s.quality_rating,
    s.on_time_delivery_pct,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(o.order_total) AS total_purchase_value,
    COUNT(DISTINCT MONTH(o.order_date)) AS active_months,
    ROUND(AVG(DATEDIFF(o.ship_date, o.order_date)), 0) AS avg_fulfillment_days,
    ROUND(s.quality_rating * 0.5 + s.on_time_delivery_pct * 0.5, 2) AS overall_performance_score,
    CASE 
        WHEN (s.quality_rating * 0.5 + s.on_time_delivery_pct * 0.5) >= 4.5 THEN 'EXCELLENT'
        WHEN (s.quality_rating * 0.5 + s.on_time_delivery_pct * 0.5) >= 4.0 THEN 'GOOD'
        WHEN (s.quality_rating * 0.5 + s.on_time_delivery_pct * 0.5) >= 3.0 THEN 'FAIR'
        ELSE 'POOR'
    END AS supplier_tier,
    s.is_active
FROM suppliers s
LEFT JOIN orders o ON s.supplier_id = o.supplier_id AND o.order_type = 'PURCHASE'
WHERE s.is_active = TRUE
GROUP BY s.supplier_id, s.supplier_name, s.country, s.contact_person, s.contact_email,
         s.payment_terms, s.lead_time_days, s.quality_rating, s.on_time_delivery_pct, s.is_active;

-- ============================================================================
-- EMPLOYEE AND OPERATIONAL VIEWS
-- ============================================================================

-- 8. Employee Directory View
DROP VIEW IF EXISTS v_employee_directory;
CREATE VIEW v_employee_directory AS
SELECT 
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    e.email,
    e.phone,
    e.position,
    e.department,
    w.warehouse_name,
    r.role_name,
    e.hire_date,
    DATEDIFF(CURDATE(), e.hire_date) / 365.25 AS years_employed,
    e.salary,
    CASE 
        WHEN e.is_active = TRUE THEN 'ACTIVE'
        ELSE 'INACTIVE'
    END AS employment_status,
    e.updated_at
FROM employees e
LEFT JOIN warehouses w ON e.warehouse_id = w.warehouse_id
LEFT JOIN roles r ON e.role_id = r.role_id
ORDER BY e.employee_id;

-- 9. Stock Movement Activity View
DROP VIEW IF EXISTS v_stock_movement_activity;
CREATE VIEW v_stock_movement_activity AS
SELECT 
    DATE(sm.movement_date) AS movement_date,
    sm.movement_type,
    COUNT(*) AS movement_count,
    SUM(sm.quantity_moved) AS total_quantity_moved,
    COUNT(DISTINCT sm.product_id) AS products_involved,
    COUNT(DISTINCT sm.employee_id) AS employees_involved,
    COUNT(DISTINCT CASE WHEN sm.from_location_id IS NOT NULL THEN sm.from_location_id END) AS from_locations,
    COUNT(DISTINCT CASE WHEN sm.to_location_id IS NOT NULL THEN sm.to_location_id END) AS to_locations
FROM stock_movements sm
GROUP BY DATE(sm.movement_date), sm.movement_type
ORDER BY movement_date DESC;

-- 10. Shipment Status View
DROP VIEW IF EXISTS v_shipment_tracking;
CREATE VIEW v_shipment_tracking AS
SELECT 
    sh.shipment_id,
    o.order_number,
    sh.tracking_number,
    sh.carrier_name,
    sh.shipment_status,
    sh.ship_date,
    sh.estimated_delivery,
    sh.actual_delivery_date,
    DATEDIFF(CURDATE(), sh.ship_date) AS days_in_transit,
    CASE 
        WHEN sh.actual_delivery_date IS NOT NULL THEN 'DELIVERED'
        WHEN sh.shipment_status = 'IN_TRANSIT' AND CURDATE() > sh.estimated_delivery THEN 'DELAYED'
        WHEN sh.shipment_status IN ('IN_TRANSIT', 'OUT_FOR_DELIVERY') THEN 'ON_WAY'
        ELSE sh.shipment_status
    END AS delivery_status,
    sh.shipment_cost,
    w.warehouse_name
FROM shipments sh
JOIN orders o ON sh.order_id = o.order_id
JOIN warehouses w ON o.warehouse_id = w.warehouse_id
ORDER BY sh.ship_date DESC;

-- ============================================================================
-- FINANCIAL AND ANALYTICS VIEWS
-- ============================================================================

-- 11. Inventory Value Analysis View
DROP VIEW IF EXISTS v_inventory_value_analysis;
CREATE VIEW v_inventory_value_analysis AS
SELECT 
    w.warehouse_id,
    w.warehouse_name,
    c.category_id,
    c.category_name,
    COUNT(DISTINCT i.product_id) AS unique_products,
    SUM(i.quantity_on_hand) AS total_units,
    ROUND(SUM(i.quantity_on_hand * p.cost_price), 2) AS total_cost_value,
    ROUND(SUM(i.quantity_on_hand * p.standard_price), 2) AS total_selling_value,
    ROUND(SUM(i.quantity_on_hand * (p.standard_price - p.cost_price)), 2) AS total_potential_profit,
    ROUND(AVG(i.quantity_on_hand), 2) AS avg_units_per_product,
    MAX(i.last_counted_date) AS last_inventory_check
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
JOIN warehouses w ON i.warehouse_id = w.warehouse_id
WHERE p.is_active = TRUE
GROUP BY w.warehouse_id, w.warehouse_name, c.category_id, c.category_name;

-- 12. Price Changes History View
DROP VIEW IF EXISTS v_price_changes;
CREATE VIEW v_price_changes AS
SELECT 
    ph.price_history_id,
    p.product_id,
    p.product_name,
    p.sku,
    ph.old_cost_price,
    ph.new_cost_price,
    ROUND(((ph.new_cost_price - ph.old_cost_price) / ph.old_cost_price * 100), 2) AS cost_change_pct,
    ph.old_selling_price,
    ph.new_selling_price,
    ROUND(((ph.new_selling_price - ph.old_selling_price) / ph.old_selling_price * 100), 2) AS selling_price_change_pct,
    ph.effective_date,
    ph.change_reason,
    CONCAT(e.first_name, ' ', e.last_name) AS changed_by,
    ph.changed_at
FROM price_history ph
JOIN products p ON ph.product_id = p.product_id
LEFT JOIN employees e ON ph.changed_by = e.employee_id
ORDER BY ph.changed_at DESC;

-- ============================================================================
-- AUDIT AND COMPLIANCE VIEWS
-- ============================================================================

-- 13. Audit Log Summary View
DROP VIEW IF EXISTS v_audit_summary;
CREATE VIEW v_audit_summary AS
SELECT 
    DATE(al.timestamp) AS audit_date,
    al.action_type,
    al.table_name,
    COUNT(*) AS action_count,
    COUNT(DISTINCT al.user_id) AS users_involved,
    COUNT(DISTINCT al.record_id) AS records_affected,
    COUNT(CASE WHEN al.status = 'SUCCESS' THEN 1 END) AS successful_actions,
    COUNT(CASE WHEN al.status = 'FAILED' THEN 1 END) AS failed_actions
FROM audit_logs al
GROUP BY DATE(al.timestamp), al.action_type, al.table_name
ORDER BY audit_date DESC;

-- ============================================================================
-- COMPLIANCE VIEWS
-- ============================================================================

-- 14. Data Quality View
DROP VIEW IF EXISTS v_data_quality_report;
CREATE VIEW v_data_quality_report AS
SELECT 
    'products_without_supplier' AS data_quality_check,
    COUNT(*) AS issue_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM products WHERE is_active = TRUE) * 100, 2) AS percentage
FROM products
WHERE supplier_id IS NULL AND is_active = TRUE

UNION ALL

SELECT 
    'locations_with_zero_capacity',
    COUNT(*),
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM locations WHERE is_active = TRUE) * 100, 2)
FROM locations
WHERE capacity_units = 0 AND is_active = TRUE

UNION ALL

SELECT 
    'orders_without_required_date',
    COUNT(*),
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM orders) * 100, 2)
FROM orders
WHERE required_date IS NULL

UNION ALL

SELECT 
    'inventory_with_missing_count_date',
    COUNT(*),
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM inventory) * 100, 2)
FROM inventory
WHERE last_counted_date IS NULL;

-- ============================================================================
-- DISPLAY VIEW INFORMATION
-- ============================================================================

SHOW FULL TABLES IN stockflow_db WHERE TABLE_TYPE = 'VIEW';

SELECT 'All views created successfully!' AS status;

COMMIT;
