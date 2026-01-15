# StockFlow DB - Command Reference Guide

Quick reference for all MySQL commands to use with StockFlow DB.

---

## 1. CONNECTION & ACCESS

### Connect to Database
```bash
sudo mysql -u root stockflow_db
```

### Check Database Status
```bash
sudo mysql -u root -e "SHOW DATABASES;"
```

### Show All Tables
```bash
sudo mysql -u root stockflow_db -e "SHOW TABLES;"
```

### Show All Views
```bash
sudo mysql -u root stockflow_db -e "SHOW FULL TABLES WHERE Table_type = 'VIEW';"
```

### Show All Procedures
```bash
sudo mysql -u root stockflow_db -e "SELECT ROUTINE_NAME FROM INFORMATION_SCHEMA.ROUTINES WHERE ROUTINE_SCHEMA = 'stockflow_db';"
```

---

## 2. INVENTORY VIEWS (QUERIES)

### View Real-Time Inventory Summary
```sql
SELECT * FROM v_inventory_summary;
```

### Check Low Stock Items
```sql
SELECT * FROM v_low_stock_alert;
```

### View Warehouse Utilization
```sql
SELECT * FROM v_warehouse_utilization;
```

### Get Inventory Value Analysis
```sql
SELECT * FROM v_inventory_value_analysis;
```

### Stock Movement Activity Tracking
```sql
SELECT * FROM v_stock_movement_activity;
```

### Product Performance Metrics
```sql
SELECT * FROM v_product_performance;
```

### Supplier Performance Scores
```sql
SELECT * FROM v_supplier_performance;
```

### Sales Performance Dashboard
```sql
SELECT * FROM v_sales_performance;
```

### Order Summary with Tracking
```sql
SELECT * FROM v_order_summary;
```

### Shipment Tracking Status
```sql
SELECT * FROM v_shipment_tracking;
```

### Price Change History
```sql
SELECT * FROM v_price_changes;
```

### Employee Directory
```sql
SELECT * FROM v_employee_directory;
```

### Audit Summary for Compliance
```sql
SELECT * FROM v_audit_summary;
```

### Data Quality Report
```sql
SELECT * FROM v_data_quality_report;
```

---

## 3. STORED PROCEDURES (BUSINESS OPERATIONS)

### Create a Purchase Order
```sql
CALL sp_create_purchase_order(
    2,           -- supplier_id
    1,           -- warehouse_id
    50,          -- product_id
    100,         -- quantity
    @po_id,
    @status
);
SELECT @po_id as order_id, @status as result;
```

### Record Stock Movement Between Locations
```sql
CALL sp_record_stock_movement(
    1,            -- product_id
    1,            -- from_location_id
    2,            -- to_location_id
    5,            -- quantity
    'RESTOCK',    -- reason
    1,            -- employee_id
    @movement_id,
    @status
);
SELECT @movement_id as movement_id, @status as status;
```

### Update Reorder Status
```sql
CALL sp_update_reorder_status(@updated_count);
SELECT @updated_count as products_updated;
```

### Complete an Order
```sql
CALL sp_complete_order(
    1,            -- order_id
    @result
);
SELECT @result as completion_status;
```

### Generate Inventory Report
```sql
CALL sp_generate_inventory_report(
    @total_value,
    @total_items,
    @low_stock_count
);
SELECT 
    @total_value as total_inventory_value,
    @total_items as total_items_in_stock,
    @low_stock_count as items_below_reorder;
```

### Get Low Stock Items
```sql
CALL sp_get_low_stock_items();
```

### Get Monthly Sales Summary
```sql
CALL sp_get_monthly_sales_summary(
    2026,        -- year
    1            -- month
);
```

### Get Supplier Performance
```sql
CALL sp_get_supplier_performance(@avg_rating);
SELECT @avg_rating as average_supplier_rating;
```

### Get Warehouse Utilization
```sql
CALL sp_get_warehouse_utilization(
    1            -- warehouse_id
);
```

### Archive Old Records
```sql
CALL sp_archive_old_records(
    365,         -- days_old
    @archived_count
);
SELECT @archived_count as records_archived;
```

### Recalculate Inventory Values
```sql
CALL sp_recalculate_inventory_values(@new_total_value);
SELECT @new_total_value as updated_inventory_value;
```

### Update Supplier Rating
```sql
CALL sp_update_supplier_rating(
    1,           -- supplier_id
    @new_rating
);
SELECT @new_rating as updated_rating;
```

---

## 4. BASIC TABLE QUERIES

### View All Warehouses
```sql
SELECT * FROM warehouses;
```

### View All Products
```sql
SELECT product_id, product_name, sku, category_id, cost_price, standard_price FROM products;
```

### View All Employees
```sql
SELECT employee_id, first_name, last_name, email, role_id, manager_id FROM employees;
```

### View All Suppliers
```sql
SELECT supplier_id, supplier_name, contact_person, email, phone FROM suppliers;
```

### View All Orders
```sql
SELECT order_id, order_date, order_type, order_status, supplier_id, warehouse_id FROM orders;
```

### View All Inventory Records
```sql
SELECT inventory_id, product_id, warehouse_id, quantity_on_hand, quantity_reserved FROM inventory;
```

### View All Stock Movements
```sql
SELECT movement_id, product_id, movement_type, quantity_moved, movement_date FROM stock_movements;
```

### View All Shipments
```sql
SELECT shipment_id, order_id, shipment_date, tracking_number, shipment_status FROM shipments;
```

### View All Price History
```sql
SELECT * FROM price_history ORDER BY change_date DESC;
```

---

## 5. DATA INSERTION (MANUAL ENTRY)

### Add New Product
```sql
INSERT INTO products (
    product_name, sku, category_id, supplier_id,
    cost_price, standard_price, reorder_level, reorder_quantity
) VALUES (
    'New Product', 'SKU-001', 1, 1,
    50.00, 99.99, 10, 50
);
```

### Add New Supplier
```sql
INSERT INTO suppliers (
    supplier_name, contact_person, email, phone, city, country
) VALUES (
    'New Supplier Co', 'John Doe', 'john@supplier.com', '+91-9999999999',
    'Mumbai', 'India'
);
```

### Add New Employee
```sql
INSERT INTO employees (
    first_name, last_name, email, phone, role_id, manager_id, salary
) VALUES (
    'John', 'Doe', 'john.doe@company.com', '+91-8888888888',
    3, 1, 50000
);
```

### Add New Warehouse
```sql
INSERT INTO warehouses (
    warehouse_name, city, state, country, manager_id, capacity_units
) VALUES (
    'New Warehouse', 'Mumbai', 'MH', 'India', 1, 10000
);
```

---

## 6. DATA UPDATES (MODIFICATIONS)

### Update Product Price
```sql
UPDATE products SET standard_price = 150.00 WHERE product_id = 1;
```

### Update Inventory Quantity
```sql
UPDATE inventory SET quantity_on_hand = 100 WHERE inventory_id = 1;
```

### Update Order Status
```sql
UPDATE orders SET order_status = 'DELIVERED' WHERE order_id = 1;
```

### Update Employee Salary
```sql
UPDATE employees SET salary = 60000 WHERE employee_id = 1;
```

### Update Supplier Contact
```sql
UPDATE suppliers SET email = 'newemail@supplier.com' WHERE supplier_id = 1;
```

---

## 7. DATA DELETION (USE WITH CAUTION)

### Delete a Product (if no orders)
```sql
DELETE FROM products WHERE product_id = 1;
```

### Delete an Order (if not delivered)
```sql
DELETE FROM orders WHERE order_id = 1 AND order_status IN ('PENDING', 'CANCELLED');
```

### Delete Inventory Record
```sql
DELETE FROM inventory WHERE inventory_id = 1;
```

### Delete Old Stock Movements (before specific date)
```sql
DELETE FROM stock_movements WHERE movement_date < '2025-01-01';
```

---

## 8. ANALYTICS & REPORTING

### Total Inventory Value by Warehouse
```sql
SELECT 
    w.warehouse_name,
    COUNT(i.inventory_id) as total_items,
    SUM(i.quantity_on_hand * p.standard_price) as total_value
FROM inventory i
JOIN warehouses w ON i.warehouse_id = w.warehouse_id
JOIN products p ON i.product_id = p.product_id
GROUP BY w.warehouse_id, w.warehouse_name;
```

### Sales by Product Category
```sql
SELECT 
    c.category_name,
    COUNT(oi.order_item_id) as orders,
    SUM(oi.line_total) as total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name;
```

### Top 10 Products by Sales
```sql
SELECT 
    p.product_name,
    COUNT(oi.order_item_id) as order_count,
    SUM(oi.quantity_ordered) as total_quantity,
    SUM(oi.line_total) as total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY total_revenue DESC
LIMIT 10;
```

### Supplier Performance Comparison
```sql
SELECT 
    s.supplier_name,
    COUNT(o.order_id) as total_orders,
    ROUND(AVG(DATEDIFF(o.received_date, o.order_date)), 2) as avg_days_to_deliver,
    s.supplier_performance_rating
FROM orders o
JOIN suppliers s ON o.supplier_id = s.supplier_id
WHERE o.order_status = 'DELIVERED'
GROUP BY s.supplier_id, s.supplier_name;
```

### Inventory Turnover Analysis
```sql
SELECT 
    p.product_name,
    i.quantity_on_hand,
    COUNT(sm.movement_id) as total_movements,
    MAX(sm.movement_date) as last_movement
FROM inventory i
JOIN products p ON i.product_id = p.product_id
LEFT JOIN stock_movements sm ON i.product_id = sm.product_id
GROUP BY i.inventory_id, p.product_id
ORDER BY total_movements DESC;
```

### Employee Order Activity
```sql
SELECT 
    CONCAT(e.first_name, ' ', e.last_name) as employee_name,
    r.role_name,
    COUNT(o.order_id) as orders_created,
    COUNT(DISTINCT o.supplier_id) as unique_suppliers
FROM employees e
JOIN roles r ON e.role_id = r.role_id
LEFT JOIN orders o ON e.employee_id = o.created_by
GROUP BY e.employee_id;
```

---

## 9. MAINTENANCE COMMANDS

### Optimize All Tables
```sql
OPTIMIZE TABLE warehouses, products, inventory, orders, suppliers, employees, 
    categories, locations, order_items, stock_movements, price_history, 
    shipments, audit_logs, notifications, roles;
```

### Analyze Table Statistics
```sql
ANALYZE TABLE warehouses;
ANALYZE TABLE products;
ANALYZE TABLE inventory;
ANALYZE TABLE orders;
```

### Check Table Integrity
```sql
CHECK TABLE warehouses, products, inventory, orders;
```

### Repair Table (if needed)
```sql
REPAIR TABLE inventory;
```

### Show Table Indexes
```sql
SHOW INDEXES FROM inventory;
```

### Show Table Structure
```sql
DESCRIBE inventory;
```

---

## 10. BACKUP & RECOVERY

### Create Database Backup
```bash
sudo mysqldump -u root stockflow_db > stockflow_db_backup_$(date +%Y%m%d_%H%M%S).sql
```

### Restore from Backup
```bash
sudo mysql -u root stockflow_db < stockflow_db_backup_20260115_000000.sql
```

### Export Specific Table
```bash
sudo mysqldump -u root stockflow_db products > products_backup.sql
```

### Export to CSV
```bash
sudo mysql -u root stockflow_db -e "SELECT * FROM inventory INTO OUTFILE '/tmp/inventory_export.csv' FIELDS TERMINATED BY ',';"
```

---

## 11. TRIGGER & CONSTRAINT VALIDATION

### List All Triggers
```sql
SELECT TRIGGER_NAME, EVENT_MANIPULATION, EVENT_OBJECT_TABLE, ACTION_STATEMENT 
FROM INFORMATION_SCHEMA.TRIGGERS 
WHERE TRIGGER_SCHEMA = 'stockflow_db';
```

### Disable a Trigger Temporarily
```sql
ALTER TABLE inventory DISABLE TRIGGER trg_update_inventory_timestamp;
```

### Re-enable a Trigger
```sql
ALTER TABLE inventory ENABLE TRIGGER trg_update_inventory_timestamp;
```

### Show Foreign Keys
```sql
SELECT CONSTRAINT_NAME, TABLE_NAME, REFERENCED_TABLE_NAME 
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
WHERE TABLE_SCHEMA = 'stockflow_db' AND REFERENCED_TABLE_NAME IS NOT NULL;
```

---

## 12. TRANSACTION MANAGEMENT

### Start a Transaction
```sql
START TRANSACTION;
```

### Commit Changes
```sql
COMMIT;
```

### Rollback Changes
```sql
ROLLBACK;
```

### Example Transaction
```sql
START TRANSACTION;

UPDATE inventory SET quantity_on_hand = quantity_on_hand - 10 WHERE product_id = 1;
UPDATE inventory SET quantity_on_hand = quantity_on_hand + 10 WHERE product_id = 2;

COMMIT;
```

---

## 13. USER & PERMISSION MANAGEMENT

### Create a New Database User
```sql
CREATE USER 'warehouse_user'@'localhost' IDENTIFIED BY 'password123';
```

### Grant Privileges to User
```sql
GRANT SELECT, INSERT, UPDATE ON stockflow_db.* TO 'warehouse_user'@'localhost';
FLUSH PRIVILEGES;
```

### Show User Privileges
```sql
SHOW GRANTS FOR 'warehouse_user'@'localhost';
```

### Revoke Privileges
```sql
REVOKE ALL PRIVILEGES ON stockflow_db.* FROM 'warehouse_user'@'localhost';
FLUSH PRIVILEGES;
```

### Drop User
```sql
DROP USER 'warehouse_user'@'localhost';
```

---

## 14. PERFORMANCE MONITORING

### Show Current Connections
```sql
SHOW PROCESSLIST;
```

### Show Query Performance
```sql
EXPLAIN SELECT * FROM inventory WHERE warehouse_id = 1;
```

### Show Table Size
```sql
SELECT 
    table_name,
    ROUND((data_length + index_length) / 1024 / 1024, 2) as size_mb
FROM information_schema.tables
WHERE table_schema = 'stockflow_db'
ORDER BY size_mb DESC;
```

### Show Row Count by Table
```sql
SELECT 
    table_name,
    table_rows
FROM information_schema.tables
WHERE table_schema = 'stockflow_db'
ORDER BY table_rows DESC;
```

---

## 15. QUICK TEST SCENARIOS

### Scenario 1: Complete Purchase Flow
```sql
-- 1. Create Purchase Order
CALL sp_create_purchase_order(1, 1, 2, 50, @po_id, @status);

-- 2. View the created order
SELECT * FROM v_order_summary WHERE order_id = @po_id;

-- 3. Record stock receipt
UPDATE order_items SET quantity_received = 50 WHERE order_id = @po_id;

-- 4. Complete the order
CALL sp_complete_order(@po_id, @completion_status);

-- 5. Check updated inventory
SELECT * FROM v_inventory_summary WHERE product_id = 2;
```

### Scenario 2: Stock Movement & Audit Trail
```sql
-- 1. Record a stock movement
CALL sp_record_stock_movement(1, 1, 2, 10, 'RESTOCK', 1, @movement_id, @status);

-- 2. View the movement
SELECT * FROM stock_movements WHERE movement_id = @movement_id;

-- 3. Check audit logs
SELECT * FROM audit_logs WHERE table_name = 'stock_movements' ORDER BY timestamp DESC LIMIT 5;
```

### Scenario 3: Inventory Analysis
```sql
-- 1. Get inventory summary
SELECT * FROM v_inventory_summary WHERE stock_status = 'LOW';

-- 2. Get low stock items
CALL sp_get_low_stock_items();

-- 3. Check warehouse utilization
SELECT * FROM v_warehouse_utilization;
```

---

## 16. TIPS & BEST PRACTICES

### Always Use Transactions for Critical Operations
```sql
START TRANSACTION;
-- Your operations here
COMMIT;
```

### Check for Constraints Before Deleting
```sql
-- Before deleting, check if there are dependent records
SELECT * FROM orders WHERE supplier_id = 1;
DELETE FROM suppliers WHERE supplier_id = 1;
```

### Use LIMIT to Avoid Large Result Sets
```sql
SELECT * FROM inventory LIMIT 100;  -- Instead of SELECT * FROM inventory
```

### Always Backup Before Major Changes
```bash
sudo mysqldump -u root stockflow_db > backup_before_changes.sql
```

### Monitor Slow Queries
```sql
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 2;
```

---

## Emergency Commands

### Check Database Health
```bash
sudo mysql -u root stockflow_db -e "SHOW TABLE STATUS;"
```

### Reset Auto-Increment
```sql
ALTER TABLE orders AUTO_INCREMENT = 1;
```

### Clear Notifications Table
```sql
DELETE FROM notifications WHERE created_at < DATE_SUB(NOW(), INTERVAL 30 DAY);
```

### Disable Safe Update Mode (if needed)
```sql
SET SQL_SAFE_UPDATES = 0;
```

---

## Connection Tips

### Connect from Terminal
```bash
sudo mysql -u root stockflow_db
```

### Run SQL File
```bash
sudo mysql -u root stockflow_db < /path/to/file.sql
```

### Run Single Command
```bash
sudo mysql -u root stockflow_db -e "SELECT * FROM products LIMIT 5;"
```

### Exit MySQL
```sql
EXIT;
```

---

**Last Updated**: January 15, 2026  
**Database Version**: MySQL 8.0+  
**Schema Version**: 1.0.0
