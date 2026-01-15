-- ============================================================================
-- StockFlow DB - Table Indexes for Performance Optimization
-- Version: 1.0.0
-- Purpose: Create strategic indexes for query optimization
-- ============================================================================

USE stockflow_db;

-- ============================================================================
-- PERFORMANCE INDEXES
-- ============================================================================

-- Composite indexes for frequently used queries
CREATE INDEX idx_inventory_summary ON inventory(warehouse_id, product_id, quantity_on_hand);
CREATE INDEX idx_order_search ON orders(order_status, order_type, order_date);
CREATE INDEX idx_movement_audit ON stock_movements(employee_id, movement_date, movement_type);
CREATE INDEX idx_product_search ON products(category_id, supplier_id, is_active, standard_price);
CREATE INDEX idx_shipment_tracking ON shipments(tracking_number, shipment_status, estimated_delivery);
CREATE INDEX idx_employee_search ON employees(warehouse_id, is_active, role_id, hire_date);

-- Indexes for foreign key relationships (already included in table creation)
-- These improve JOIN performance significantly

-- Full-text indexes for text search (optional, for advanced search)
CREATE FULLTEXT INDEX idx_product_fulltext ON products(product_name, description);
CREATE FULLTEXT INDEX idx_supplier_fulltext ON suppliers(supplier_name, contact_person);

-- Date-based indexes for range queries and reporting
CREATE INDEX idx_movement_date_range ON stock_movements(movement_date, movement_time);
CREATE INDEX idx_order_date_range ON orders(order_date, required_date, ship_date);
CREATE INDEX idx_shipment_date_range ON shipments(ship_date, estimated_delivery, actual_delivery_date);

-- Status-based indexes for filtering
CREATE INDEX idx_product_active_category ON products(is_active, category_id);
CREATE INDEX idx_location_active_warehouse ON locations(is_active, warehouse_id);
CREATE INDEX idx_warehouse_active_country ON warehouses(is_active, country, city);

-- Quantity-based indexes for inventory analysis
CREATE INDEX idx_inventory_levels ON inventory(quantity_on_hand, quantity_reserved, reorder_status);

-- ============================================================================
-- UNIQUE INDEXES (for data validation)
-- ============================================================================

-- Already defined in table creation, but documenting here
-- warehouse_name (UNIQUE)
-- sku (UNIQUE)
-- supplier_name (UNIQUE)
-- order_number (UNIQUE)
-- email (employee) (UNIQUE)
-- role_name (UNIQUE)
-- Composite: warehouse_id, zone_code, bin_number (UNIQUE)
-- Composite: product_id, location_id (UNIQUE)

-- ============================================================================
-- INDEX STATISTICS
-- ============================================================================

-- Analyze tables to update index statistics for query optimizer
ANALYZE TABLE warehouses;
ANALYZE TABLE products;
ANALYZE TABLE categories;
ANALYZE TABLE suppliers;
ANALYZE TABLE employees;
ANALYZE TABLE roles;
ANALYZE TABLE orders;
ANALYZE TABLE order_items;
ANALYZE TABLE locations;
ANALYZE TABLE inventory;
ANALYZE TABLE stock_movements;
ANALYZE TABLE price_history;
ANALYZE TABLE shipments;
ANALYZE TABLE audit_logs;
ANALYZE TABLE notifications;

-- ============================================================================
-- INDEX MONITORING QUERIES
-- ============================================================================

-- Query to check index usage and effectiveness:
/*
SELECT OBJECT_SCHEMA, OBJECT_NAME, COUNT_READ, COUNT_WRITE, COUNT_DELETE, COUNT_UPDATE
FROM performance_schema.table_io_waits_summary_by_index_usage
WHERE OBJECT_SCHEMA = 'stockflow_db'
ORDER BY COUNT_READ DESC;
*/

-- Query to identify unused indexes:
/*
SELECT object_schema, object_name, index_name
FROM performance_schema.table_io_waits_summary_by_index_usage
WHERE OBJECT_SCHEMA = 'stockflow_db'
AND COUNT_READ = 0 AND COUNT_WRITE = 0
AND INDEX_NAME NOT LIKE 'PRIMARY'
ORDER BY object_name;
*/

-- Query to check index size:
/*
SELECT 
    OBJECT_SCHEMA,
    OBJECT_NAME,
    INDEX_NAME,
    STAT_NAME,
    STAT_VALUE * @@innodb_page_size / 1024 / 1024 AS size_mb
FROM mysql.innodb_index_stats
WHERE OBJECT_SCHEMA = 'stockflow_db'
AND STAT_NAME = 'size'
ORDER BY STAT_VALUE DESC;
*/

-- ============================================================================
-- QUERY EXECUTION PLAN OPTIMIZATION
-- ============================================================================

-- Enable query profiling for performance analysis:
-- SET SESSION profiling = 1;
-- SELECT ... (your query)
-- SHOW PROFILES;
-- SHOW PROFILE FOR QUERY 1;

COMMIT;

SELECT 'All indexes created and analyzed successfully!' AS status;
