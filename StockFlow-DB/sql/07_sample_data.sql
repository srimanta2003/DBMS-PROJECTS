-- ============================================================================
-- StockFlow DB - Sample Data
-- Version: 1.0.0
-- Purpose: Insert realistic sample data for testing and demonstration
-- ============================================================================

USE stockflow_db;

-- ============================================================================
-- DISABLE FOREIGN KEY CHECKS TEMPORARILY
-- ============================================================================

SET FOREIGN_KEY_CHECKS = 0;

-- ============================================================================
-- INSERT ROLES
-- ============================================================================

INSERT INTO roles (role_name, description, permission_level, is_system_role) VALUES
('ADMIN', 'System Administrator - Full access', 100, TRUE),
('MANAGER', 'Warehouse Manager - Manage operations', 80, TRUE),
('SUPERVISOR', 'Supervisor - Supervise staff', 60, TRUE),
('STAFF', 'Warehouse Staff - Basic operations', 40, TRUE),
('VIEWER', 'Viewer - Read-only access', 20, TRUE);

-- ============================================================================
-- INSERT CATEGORIES
-- ============================================================================

INSERT INTO categories (category_name, parent_category_id, description, display_order, is_active) VALUES
('Electronics', NULL, 'Electronic devices and accessories', 1, TRUE),
('Computers', 1, 'Computers and peripherals', 2, TRUE),
('Mobile Devices', 1, 'Smartphones and tablets', 3, TRUE),
('Food & Beverage', NULL, 'Food and beverage products', 4, TRUE),
('Beverages', 4, 'Drinks and beverages', 5, TRUE),
('Snacks', 4, 'Snack items', 6, TRUE),
('Clothing', NULL, 'Apparel and accessories', 7, TRUE),
('Footwear', 7, 'Shoes and boots', 8, TRUE),
('Office Supplies', NULL, 'Office and stationery items', 9, TRUE),
('Furniture', NULL, 'Office and home furniture', 10, TRUE);

-- ============================================================================
-- INSERT WAREHOUSES
-- ============================================================================

INSERT INTO warehouses (warehouse_name, city, state, country, postal_code, 
                        total_capacity, current_usage, manager_id, phone, 
                        email, established_date, is_active) VALUES
('Central Distribution Center', 'New York', 'NY', 'USA', '10001', 50000.00, 0, NULL, 
 '+1-212-555-0101', 'central@stockflow.com', '2020-01-15', TRUE),
('East Coast Hub', 'Boston', 'MA', 'USA', '02101', 35000.00, 0, NULL, 
 '+1-617-555-0102', 'east@stockflow.com', '2021-03-20', TRUE),
('West Coast Facility', 'Los Angeles', 'CA', 'USA', '90001', 45000.00, 0, NULL, 
 '+1-213-555-0103', 'west@stockflow.com', '2020-06-10', TRUE),
('Midwest Regional', 'Chicago', 'IL', 'USA', '60601', 40000.00, 0, NULL, 
 '+1-312-555-0104', 'midwest@stockflow.com', '2021-01-05', TRUE),
('Southern Distribution', 'Atlanta', 'GA', 'USA', '30303', 38000.00, 0, NULL, 
 '+1-404-555-0105', 'south@stockflow.com', '2020-09-12', TRUE);

-- ============================================================================
-- INSERT EMPLOYEES
-- ============================================================================

INSERT INTO employees (first_name, last_name, email, phone, warehouse_id, 
                       department, position, role_id, hire_date, salary, is_active, manager_id) VALUES
('John', 'Smith', 'john.smith@stockflow.com', '+1-212-555-1001', 1, 'Management', 'Warehouse Director', 1, '2019-06-01', 85000.00, TRUE, NULL),
('Sarah', 'Johnson', 'sarah.johnson@stockflow.com', '+1-212-555-1002', 1, 'Operations', 'Warehouse Manager', 2, '2020-02-15', 65000.00, TRUE, 1),
('Mike', 'Brown', 'mike.brown@stockflow.com', '+1-212-555-1003', 1, 'Operations', 'Supervisor', 3, '2020-08-20', 50000.00, TRUE, 2),
('Emily', 'Davis', 'emily.davis@stockflow.com', '+1-212-555-1004', 1, 'Operations', 'Warehouse Staff', 4, '2021-01-10', 35000.00, TRUE, 3),
('James', 'Wilson', 'james.wilson@stockflow.com', '+1-212-555-1005', 1, 'Operations', 'Warehouse Staff', 4, '2021-05-15', 34000.00, TRUE, 3),
('Lisa', 'Anderson', 'lisa.anderson@stockflow.com', '+1-617-555-1006', 2, 'Operations', 'Warehouse Manager', 2, '2020-03-01', 64000.00, TRUE, 1),
('Robert', 'Taylor', 'robert.taylor@stockflow.com', '+1-617-555-1007', 2, 'Operations', 'Supervisor', 3, '2020-09-15', 49000.00, TRUE, 6),
('Jennifer', 'Garcia', 'jennifer.garcia@stockflow.com', '+1-213-555-1008', 3, 'Operations', 'Warehouse Manager', 2, '2020-04-10', 66000.00, TRUE, 1),
('David', 'Rodriguez', 'david.rodriguez@stockflow.com', '+1-213-555-1009', 3, 'Operations', 'Supervisor', 3, '2020-10-20', 51000.00, TRUE, 8),
('Maria', 'Martinez', 'maria.martinez@stockflow.com', '+1-312-555-1010', 4, 'Operations', 'Warehouse Manager', 2, '2020-05-05', 63000.00, TRUE, 1);

-- ============================================================================
-- UPDATE WAREHOUSE MANAGERS
-- ============================================================================

UPDATE warehouses SET manager_id = 1 WHERE warehouse_id = 1;
UPDATE warehouses SET manager_id = 6 WHERE warehouse_id = 2;
UPDATE warehouses SET manager_id = 8 WHERE warehouse_id = 3;
UPDATE warehouses SET manager_id = 10 WHERE warehouse_id = 4;

-- ============================================================================
-- INSERT SUPPLIERS
-- ============================================================================

INSERT INTO suppliers (supplier_name, contact_person, contact_email, contact_phone, 
                       street_address, city, state, country, postal_code, payment_terms, 
                       lead_time_days, quality_rating, on_time_delivery_pct, rating, is_active) VALUES
('TechCorp International', 'John Tech', 'john@techcorp.com', '+1-510-555-2001', 
 '123 Tech Boulevard', 'San Jose', 'CA', 'USA', '95110', 'Net-30', 7, 4.8, 98.5, 4.8, TRUE),
('Global Electronics Ltd', 'Lisa Chen', 'lisa.chen@globalelec.com', '+1-408-555-2002', 
 '456 Silicon Valley', 'Mountain View', 'CA', 'USA', '94043', 'Net-45', 10, 4.5, 95.0, 4.5, TRUE),
('Premium Beverages Inc', 'David Brown', 'david@premiumbev.com', '+1-206-555-2003', 
 '789 Beverage Lane', 'Seattle', 'WA', 'USA', '98101', 'Net-30', 5, 4.6, 97.0, 4.6, TRUE),
('Fashion Wholesale Co', 'Michelle Lee', 'michelle@fashionco.com', '+1-212-555-2004', 
 '321 Fashion Ave', 'New York', 'NY', 'USA', '10018', 'Net-60', 14, 4.2, 92.0, 4.2, TRUE),
('Office Pro Supplies', 'Robert Wilson', 'robert@officepro.com', '+1-404-555-2005', 
 '654 Commerce Drive', 'Atlanta', 'GA', 'USA', '30303', 'Net-30', 3, 4.7, 96.5, 4.7, TRUE),
('Furniture Plus', 'Angela Smith', 'angela@furnitureplus.com', '+1-312-555-2006', 
 '987 Furnish Way', 'Chicago', 'IL', 'USA', '60601', 'Net-45', 12, 4.4, 94.0, 4.4, TRUE);

-- ============================================================================
-- INSERT PRODUCTS
-- ============================================================================

INSERT INTO products (product_name, sku, category_id, supplier_id, description, unit_of_measure, 
                      reorder_level, reorder_quantity, cost_price, standard_price, weight, 
                      dimensions, shelf_life_days, barcode, is_active) VALUES
('Laptop Computer Pro', 'LAPTOP-001', 2, 1, 'High-performance laptop with 16GB RAM', 'PIECE', 5, 20, 800.00, 1299.99, 1.8, '35x24x2cm', NULL, '8001234567890', TRUE),
('Wireless Keyboard', 'KBD-WL-001', 2, 1, 'Ergonomic wireless keyboard', 'PIECE', 15, 50, 25.00, 59.99, 0.5, '40x12x3cm', NULL, '8001234567891', TRUE),
('USB-C Monitor', 'MON-USB-001', 2, 2, '27\" 4K USB-C Monitor', 'PIECE', 3, 10, 350.00, 699.99, 5.5, '60x40x8cm', NULL, '8001234567892', TRUE),
('Smartphones', 'PHONE-SM-001', 3, 2, 'Latest 5G Smartphone', 'PIECE', 10, 30, 400.00, 899.99, 0.2, '15x7x0.8cm', NULL, '8001234567893', TRUE),
('Coffee Beans Premium', 'COFFEE-PR-001', 5, 3, 'Organic premium coffee beans 1kg', 'KG', 20, 100, 8.00, 19.99, 1.0, '20x15x5cm', 365, '8001234567894', TRUE),
('Energy Drink Pack', 'DRINK-EN-001', 5, 3, '12-pack energy drinks', 'PACK', 30, 100, 3.50, 8.99, 5.0, '35x25x10cm', 180, '8001234567895', TRUE),
('Office Desk Chair', 'CHAIR-OFF-001', 10, 6, 'Ergonomic office chair with lumbar support', 'PIECE', 5, 15, 150.00, 349.99, 15.0, '65x70x105cm', NULL, '8001234567896', TRUE),
('Standing Desk', 'DESK-STAND-001', 10, 6, 'Adjustable height standing desk', 'PIECE', 3, 10, 400.00, 899.99, 30.0, '160x80x120cm', NULL, '8001234567897', TRUE),
('A4 Printer Paper', 'PAPER-A4-001', 9, 5, 'White A4 copy paper 500 sheets', 'PACK', 50, 200, 4.50, 9.99, 2.5, '25x20x5cm', NULL, '8001234567898', TRUE),
('Ballpoint Pens Box', 'PEN-BOX-001', 9, 5, 'Box of 50 ballpoint pens assorted colors', 'BOX', 30, 100, 8.00, 14.99, 0.5, '20x15x5cm', NULL, '8001234567899', TRUE);

-- ============================================================================
-- INSERT LOCATIONS
-- ============================================================================

INSERT INTO locations (warehouse_id, zone_code, bin_number, aisle, rack, level, capacity_units, 
                       current_usage, zone_type, temperature_control, is_active) VALUES
(1, 'A', 'A-01', '1', 'R1', 1, 1000.00, 0, 'AMBIENT', FALSE, TRUE),
(1, 'A', 'A-02', '1', 'R2', 1, 1000.00, 0, 'AMBIENT', FALSE, TRUE),
(1, 'B', 'B-01', '2', 'R1', 1, 800.00, 0, 'COOL', TRUE, TRUE),
(1, 'C', 'C-01', '3', 'R1', 1, 500.00, 0, 'RECEIVING', FALSE, TRUE),
(2, 'A', 'A-01', '1', 'R1', 1, 900.00, 0, 'AMBIENT', FALSE, TRUE),
(2, 'B', 'B-01', '2', 'R1', 1, 700.00, 0, 'COOL', TRUE, TRUE),
(3, 'A', 'A-01', '1', 'R1', 1, 1100.00, 0, 'AMBIENT', FALSE, TRUE),
(3, 'B', 'B-01', '2', 'R1', 1, 850.00, 0, 'COOL', TRUE, TRUE),
(4, 'A', 'A-01', '1', 'R1', 1, 950.00, 0, 'AMBIENT', FALSE, TRUE),
(5, 'A', 'A-01', '1', 'R1', 1, 920.00, 0, 'AMBIENT', FALSE, TRUE);

-- ============================================================================
-- INSERT INVENTORY
-- ============================================================================

INSERT INTO inventory (product_id, location_id, warehouse_id, quantity_on_hand, 
                       quantity_reserved, quantity_damaged, reorder_status, last_counted_date) VALUES
(1, 1, 1, 25, 5, 0, 'OK', '2026-01-10'),
(2, 1, 1, 80, 10, 0, 'OK', '2026-01-10'),
(3, 2, 1, 12, 2, 0, 'OK', '2026-01-10'),
(4, 1, 1, 45, 8, 0, 'OK', '2026-01-10'),
(5, 3, 1, 150, 20, 5, 'OK', '2026-01-10'),
(6, 3, 1, 200, 30, 0, 'OK', '2026-01-10'),
(7, 2, 1, 18, 3, 0, 'OK', '2026-01-10'),
(8, 2, 1, 10, 2, 0, 'LOW', '2026-01-10'),
(9, 1, 1, 300, 50, 10, 'OK', '2026-01-10'),
(10, 1, 1, 250, 40, 5, 'OK', '2026-01-10'),
(1, 4, 2, 30, 5, 0, 'OK', '2026-01-09'),
(2, 4, 2, 60, 8, 0, 'OK', '2026-01-09'),
(5, 5, 2, 120, 15, 3, 'OK', '2026-01-09'),
(3, 6, 3, 15, 2, 0, 'OK', '2026-01-08'),
(4, 4, 3, 40, 7, 0, 'OK', '2026-01-08'),
(7, 7, 4, 22, 4, 0, 'OK', '2026-01-07'),
(8, 7, 4, 8, 1, 0, 'CRITICAL', '2026-01-07'),
(9, 8, 5, 280, 45, 8, 'OK', '2026-01-06');

-- ============================================================================
-- INSERT ORDERS
-- ============================================================================

INSERT INTO orders (order_type, order_number, supplier_id, warehouse_id, order_date, 
                    required_date, order_status, order_total, created_by) VALUES
('PURCHASE', 'PO-2026010001', 1, 1, '2026-01-05', '2026-01-12', 'DELIVERED', 25999.80, 1),
('PURCHASE', 'PO-2026010002', 3, 1, '2026-01-06', '2026-01-11', 'CONFIRMED', 1599.90, 2),
('SALES', 'SO-2026010001', NULL, 1, '2026-01-08', '2026-01-10', 'SHIPPED', 1959.97, 3),
('SALES', 'SO-2026010002', NULL, 1, '2026-01-09', '2026-01-11', 'PENDING', 3599.96, 3),
('PURCHASE', 'PO-2026010003', 5, 2, '2026-01-07', '2026-01-10', 'PENDING', 1499.90, 6),
('SALES', 'SO-2026010003', NULL, 2, '2026-01-10', '2026-01-12', 'CONFIRMED', 2799.97, 6);

-- ============================================================================
-- INSERT ORDER ITEMS
-- ============================================================================

INSERT INTO order_items (order_id, product_id, quantity_ordered, quantity_received, unit_price, 
                         discount_pct, item_status) VALUES
(1, 1, 20, 20, 800.00, 0.00, 'RECEIVED'),
(2, 5, 100, 100, 8.00, 0.00, 'RECEIVED'),
(2, 6, 50, 50, 3.50, 0.00, 'RECEIVED'),
(3, 1, 2, 0, 1299.99, 0.00, 'SHIPPED'),
(3, 2, 1, 0, 59.99, 0.00, 'SHIPPED'),
(4, 4, 4, 0, 899.99, 0.00, 'PENDING'),
(5, 10, 150, 0, 9.99, 0.00, 'PENDING'),
(6, 3, 1, 0, 699.99, 5.00, 'CONFIRMED'),
(6, 7, 3, 0, 349.99, 0.00, 'CONFIRMED');

-- ============================================================================
-- INSERT SHIPMENTS
-- ============================================================================

INSERT INTO shipments (order_id, tracking_number, carrier_name, ship_date, estimated_delivery, 
                       shipment_cost, shipment_status) VALUES
(1, 'TRACK-2026-0001', 'FastShip Express', '2026-01-10', '2026-01-12', 150.00, 'DELIVERED'),
(3, 'TRACK-2026-0002', 'National Logistics', '2026-01-09', '2026-01-11', 75.00, 'IN_TRANSIT'),
(4, 'TRACK-2026-0003', 'FastShip Express', '2026-01-10', '2026-01-12', 85.00, 'SHIPPED');

-- ============================================================================
-- INSERT STOCK MOVEMENTS
-- ============================================================================

INSERT INTO stock_movements (product_id, from_location_id, to_location_id, movement_type, 
                             quantity_moved, movement_date, movement_time, reason, employee_id) VALUES
(1, 1, 2, 'TRANSFER', 10, '2026-01-08', '10:30:00', 'Inventory balancing', 3),
(2, 1, NULL, 'SHIPMENT', 5, '2026-01-09', '14:15:00', 'Customer order fulfillment', 4),
(5, 3, NULL, 'SHIPMENT', 20, '2026-01-10', '09:00:00', 'Order SO-2026010002', 4),
(8, NULL, 2, 'ADJUSTMENT', 5, '2026-01-10', '15:45:00', 'Restock from supplier', 5),
(9, 1, NULL, 'WRITE_OFF', 10, '2026-01-07', '16:20:00', 'Damaged in storage', 3);

-- ============================================================================
-- INSERT PRICE HISTORY
-- ============================================================================

INSERT INTO price_history (product_id, old_cost_price, new_cost_price, old_selling_price, 
                           new_selling_price, effective_date, change_reason, changed_by) VALUES
(1, 750.00, 800.00, 1199.99, 1299.99, '2026-01-01', 'Supplier price increase', 1),
(2, 22.00, 25.00, 54.99, 59.99, '2026-01-01', 'Market adjustment', 1),
(5, 7.00, 8.00, 17.99, 19.99, '2025-12-15', 'Cost increase due to inflation', 1);

-- ============================================================================
-- INSERT NOTIFICATIONS
-- ============================================================================

INSERT INTO notifications (user_id, notification_type, title, message, is_read, priority) VALUES
(2, 'LOW_STOCK', 'Low Stock Alert', 'Standing Desk inventory below reorder level', FALSE, 'HIGH'),
(3, 'ORDER_CREATED', 'New Sales Order', 'Order SO-2026010004 created', FALSE, 'MEDIUM'),
(1, 'SYSTEM_ALERT', 'Inventory Sync', 'Daily inventory count completed', TRUE, 'LOW');

-- ============================================================================
-- RE-ENABLE FOREIGN KEY CHECKS
-- ============================================================================

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================================
-- VERIFY DATA INSERTION
-- ============================================================================

SELECT 'Sample data inserted successfully!' AS status;

-- Display summary
SELECT 
    (SELECT COUNT(*) FROM warehouses) AS total_warehouses,
    (SELECT COUNT(*) FROM employees) AS total_employees,
    (SELECT COUNT(*) FROM products) AS total_products,
    (SELECT COUNT(*) FROM suppliers) AS total_suppliers,
    (SELECT COUNT(*) FROM locations) AS total_locations,
    (SELECT COUNT(*) FROM inventory) AS total_inventory_records,
    (SELECT COUNT(*) FROM orders) AS total_orders,
    (SELECT COUNT(*) FROM order_items) AS total_order_items,
    (SELECT COUNT(*) FROM stock_movements) AS total_movements;

COMMIT;
