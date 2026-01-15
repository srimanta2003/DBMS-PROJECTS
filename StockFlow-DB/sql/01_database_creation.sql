-- ============================================================================
-- StockFlow DB - Database and Schema Creation
-- Version: 1.0.0
-- Created: January 2026
-- Purpose: Initialize database and schema for inventory management system
-- ============================================================================

-- Step 1: Create Database
CREATE DATABASE IF NOT EXISTS stockflow_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

-- Step 2: Use the database
USE stockflow_db;

-- Step 3: Set Session Variables for Safety
SET SESSION sql_mode = 'STRICT_TRANS_TABLES';

-- ============================================================================
-- CORE DIMENSION TABLES (No dependencies)
-- ============================================================================

-- 1. ROLES TABLE
CREATE TABLE IF NOT EXISTS roles (
    role_id INT PRIMARY KEY AUTO_INCREMENT,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    permission_level INT,
    is_system_role BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_permission_level (permission_level)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Stores user roles and permission levels';

-- 2. CATEGORIES TABLE
CREATE TABLE IF NOT EXISTS categories (
    category_id INT PRIMARY KEY AUTO_INCREMENT,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    parent_category_id INT,
    description TEXT,
    display_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (parent_category_id) REFERENCES categories(category_id),
    INDEX idx_parent (parent_category_id),
    INDEX idx_is_active (is_active),
    INDEX idx_display_order (display_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Product categories with hierarchical structure';

-- 3. WAREHOUSES TABLE
CREATE TABLE IF NOT EXISTS warehouses (
    warehouse_id INT PRIMARY KEY AUTO_INCREMENT,
    warehouse_name VARCHAR(100) NOT NULL UNIQUE,
    city VARCHAR(50) NOT NULL,
    state VARCHAR(50),
    country VARCHAR(50) NOT NULL,
    postal_code VARCHAR(20),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    total_capacity DECIMAL(12,2) NOT NULL CHECK (total_capacity > 0),
    current_usage DECIMAL(12,2) DEFAULT 0 CHECK (current_usage >= 0),
    manager_id INT,
    phone VARCHAR(20),
    email VARCHAR(100),
    established_date DATE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_city_state (city, state),
    INDEX idx_is_active (is_active),
    INDEX idx_country (country)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Physical warehouse locations';

-- 4. SUPPLIERS TABLE
CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id INT PRIMARY KEY AUTO_INCREMENT,
    supplier_name VARCHAR(150) NOT NULL UNIQUE,
    contact_person VARCHAR(100),
    contact_email VARCHAR(100),
    contact_phone VARCHAR(20),
    street_address VARCHAR(150),
    city VARCHAR(50),
    state VARCHAR(50),
    country VARCHAR(50) NOT NULL,
    postal_code VARCHAR(20),
    payment_terms VARCHAR(50),
    lead_time_days INT DEFAULT 7 CHECK (lead_time_days >= 0),
    quality_rating DECIMAL(3,2) CHECK (quality_rating BETWEEN 0 AND 5),
    on_time_delivery_pct DECIMAL(5,2) CHECK (on_time_delivery_pct BETWEEN 0 AND 100),
    rating DECIMAL(3,2) CHECK (rating BETWEEN 0 AND 5),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_country (country),
    INDEX idx_rating (rating),
    INDEX idx_is_active (is_active),
    INDEX idx_supplier_name (supplier_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Supplier and vendor information';

-- ============================================================================
-- EMPLOYEE AND AUTHORIZATION TABLES
-- ============================================================================

-- 5. EMPLOYEES TABLE
CREATE TABLE IF NOT EXISTS employees (
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20),
    warehouse_id INT NOT NULL,
    department VARCHAR(50),
    position VARCHAR(100),
    role_id INT,
    hire_date DATE NOT NULL,
    salary DECIMAL(10,2) CHECK (salary >= 0),
    is_active BOOLEAN DEFAULT TRUE,
    manager_id INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id) ON DELETE RESTRICT,
    FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE SET NULL,
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id) ON DELETE SET NULL,
    INDEX idx_warehouse (warehouse_id),
    INDEX idx_role (role_id),
    INDEX idx_email (email),
    INDEX idx_is_active (is_active),
    INDEX idx_department (department)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Employee information and roles';

-- Update warehouse manager_id after employees table is created
ALTER TABLE warehouses 
ADD FOREIGN KEY (manager_id) REFERENCES employees(employee_id) ON DELETE SET NULL;

-- ============================================================================
-- PRODUCT AND INVENTORY STRUCTURE TABLES
-- ============================================================================

-- 6. PRODUCTS TABLE
CREATE TABLE IF NOT EXISTS products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(150) NOT NULL,
    sku VARCHAR(50) NOT NULL UNIQUE,
    category_id INT NOT NULL,
    supplier_id INT,
    description TEXT,
    unit_of_measure VARCHAR(20) DEFAULT 'PIECE',
    reorder_level INT DEFAULT 10 CHECK (reorder_level > 0),
    reorder_quantity INT DEFAULT 100 CHECK (reorder_quantity > 0),
    cost_price DECIMAL(10,2) NOT NULL CHECK (cost_price > 0),
    standard_price DECIMAL(10,2) NOT NULL CHECK (standard_price > 0),
    weight DECIMAL(10,3),
    dimensions VARCHAR(50),
    shelf_life_days INT CHECK (shelf_life_days IS NULL OR shelf_life_days > 0),
    barcode VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE RESTRICT,
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL,
    INDEX idx_sku (sku),
    INDEX idx_category (category_id),
    INDEX idx_supplier (supplier_id),
    INDEX idx_is_active (is_active),
    INDEX idx_barcode (barcode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Product catalog and specifications';

-- 7. LOCATIONS TABLE
CREATE TABLE IF NOT EXISTS locations (
    location_id INT PRIMARY KEY AUTO_INCREMENT,
    warehouse_id INT NOT NULL,
    zone_code VARCHAR(20) NOT NULL,
    bin_number VARCHAR(20),
    aisle VARCHAR(10),
    rack VARCHAR(10),
    level INT,
    capacity_units DECIMAL(12,2) NOT NULL CHECK (capacity_units > 0),
    current_usage DECIMAL(12,2) DEFAULT 0 CHECK (current_usage >= 0),
    zone_type VARCHAR(50),
    temperature_control BOOLEAN DEFAULT FALSE,
    temperature_min DECIMAL(5,2),
    temperature_max DECIMAL(5,2),
    humidity_control BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id) ON DELETE CASCADE,
    UNIQUE KEY unique_location (warehouse_id, zone_code, bin_number),
    INDEX idx_warehouse (warehouse_id),
    INDEX idx_zone (zone_code),
    INDEX idx_zone_type (zone_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Physical storage locations within warehouses';

-- 8. INVENTORY TABLE
CREATE TABLE IF NOT EXISTS inventory (
    inventory_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    location_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    quantity_on_hand INT DEFAULT 0 CHECK (quantity_on_hand >= 0),
    quantity_reserved INT DEFAULT 0 CHECK (quantity_reserved >= 0),
    quantity_damaged INT DEFAULT 0 CHECK (quantity_damaged >= 0),
    quantity_transit INT DEFAULT 0 CHECK (quantity_transit >= 0),
    reorder_status ENUM('OK', 'LOW', 'CRITICAL', 'EXCESS') DEFAULT 'OK',
    last_counted_date DATE,
    last_movement_date DATE,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (location_id) REFERENCES locations(location_id) ON DELETE CASCADE,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id) ON DELETE CASCADE,
    UNIQUE KEY unique_inventory (product_id, location_id),
    INDEX idx_warehouse (warehouse_id),
    INDEX idx_reorder_status (reorder_status),
    INDEX idx_quantity (quantity_on_hand),
    INDEX idx_product (product_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Real-time inventory levels by location';

-- ============================================================================
-- ORDER MANAGEMENT TABLES
-- ============================================================================

-- 9. ORDERS TABLE
CREATE TABLE IF NOT EXISTS orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    order_type ENUM('PURCHASE', 'SALES') NOT NULL,
    order_number VARCHAR(50) NOT NULL UNIQUE,
    supplier_id INT,
    customer_name VARCHAR(150),
    customer_email VARCHAR(100),
    customer_phone VARCHAR(20),
    warehouse_id INT NOT NULL,
    order_date DATE NOT NULL,
    required_date DATE,
    ship_date DATE,
    order_total DECIMAL(12,2),
    order_status ENUM('PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPED', 'DELIVERED', 'CANCELLED', 'RETURNED') DEFAULT 'PENDING',
    shipping_address TEXT,
    notes TEXT,
    created_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id) ON DELETE RESTRICT,
    FOREIGN KEY (created_by) REFERENCES employees(employee_id) ON DELETE SET NULL,
    INDEX idx_order_type (order_type),
    INDEX idx_order_status (order_status),
    INDEX idx_order_date (order_date),
    INDEX idx_required_date (required_date),
    INDEX idx_supplier (supplier_id),
    INDEX idx_warehouse (warehouse_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Purchase and sales orders';

-- 10. ORDER_ITEMS TABLE
CREATE TABLE IF NOT EXISTS order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity_ordered INT NOT NULL CHECK (quantity_ordered > 0),
    quantity_received INT DEFAULT 0 CHECK (quantity_received >= 0),
    quantity_rejected INT DEFAULT 0 CHECK (quantity_rejected >= 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    discount_pct DECIMAL(5,2) DEFAULT 0 CHECK (discount_pct BETWEEN 0 AND 100),
    line_total DECIMAL(12,2) GENERATED ALWAYS AS (quantity_ordered * unit_price * (1 - discount_pct/100)) STORED,
    item_status ENUM('PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPED', 'RECEIVED', 'REJECTED') DEFAULT 'PENDING',
    notes TEXT,
    
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE RESTRICT,
    INDEX idx_order (order_id),
    INDEX idx_product (product_id),
    INDEX idx_item_status (item_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Line items within orders';

-- ============================================================================
-- STOCK MOVEMENT AND TRANSACTION TABLES
-- ============================================================================

-- 11. STOCK_MOVEMENTS TABLE
CREATE TABLE IF NOT EXISTS stock_movements (
    movement_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    from_location_id INT,
    to_location_id INT,
    movement_type ENUM('RECEIPT', 'SHIPMENT', 'TRANSFER', 'ADJUSTMENT', 'WRITE_OFF', 'RETURN', 'DAMAGE') NOT NULL,
    quantity_moved INT NOT NULL CHECK (quantity_moved > 0),
    movement_date DATE NOT NULL,
    movement_time TIME NOT NULL,
    reference_id INT,
    reason VARCHAR(200),
    employee_id INT,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE RESTRICT,
    FOREIGN KEY (from_location_id) REFERENCES locations(location_id) ON DELETE SET NULL,
    FOREIGN KEY (to_location_id) REFERENCES locations(location_id) ON DELETE SET NULL,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE SET NULL,
    INDEX idx_movement_date (movement_date),
    INDEX idx_movement_type (movement_type),
    INDEX idx_product (product_id),
    INDEX idx_from_location (from_location_id),
    INDEX idx_to_location (to_location_id),
    INDEX idx_employee (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Complete inventory transaction history';

-- 12. PRICE_HISTORY TABLE
CREATE TABLE IF NOT EXISTS price_history (
    price_history_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    old_cost_price DECIMAL(10,2),
    new_cost_price DECIMAL(10,2) NOT NULL,
    old_selling_price DECIMAL(10,2),
    new_selling_price DECIMAL(10,2) NOT NULL,
    effective_date DATE NOT NULL,
    change_reason VARCHAR(200),
    changed_by INT,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (changed_by) REFERENCES employees(employee_id) ON DELETE SET NULL,
    INDEX idx_product (product_id),
    INDEX idx_effective_date (effective_date),
    INDEX idx_changed_at (changed_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Historical price tracking for products';

-- 13. SHIPMENTS TABLE
CREATE TABLE IF NOT EXISTS shipments (
    shipment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    tracking_number VARCHAR(50),
    carrier_name VARCHAR(100),
    ship_date DATE NOT NULL,
    estimated_delivery DATE,
    actual_delivery_date DATE,
    shipment_cost DECIMAL(10,2),
    shipment_status ENUM('PACKED', 'SHIPPED', 'IN_TRANSIT', 'OUT_FOR_DELIVERY', 'DELIVERED', 'RETURNED', 'CANCELLED') DEFAULT 'PACKED',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    UNIQUE KEY unique_tracking (tracking_number),
    INDEX idx_order (order_id),
    INDEX idx_shipment_status (shipment_status),
    INDEX idx_ship_date (ship_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Shipment tracking and logistics';

-- ============================================================================
-- AUDIT AND LOGGING TABLES
-- ============================================================================

-- 14. AUDIT_LOGS TABLE
CREATE TABLE IF NOT EXISTS audit_logs (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    action_type ENUM('INSERT', 'UPDATE', 'DELETE', 'EXECUTE', 'LOGIN', 'LOGOUT') NOT NULL,
    table_name VARCHAR(100),
    record_id INT,
    old_value JSON,
    new_value JSON,
    ip_address VARCHAR(45),
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20),
    error_message TEXT,
    
    FOREIGN KEY (user_id) REFERENCES employees(employee_id) ON DELETE RESTRICT,
    INDEX idx_user (user_id),
    INDEX idx_timestamp (timestamp),
    INDEX idx_table (table_name),
    INDEX idx_action (action_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Complete audit trail for compliance and security';

-- 15. NOTIFICATIONS TABLE
CREATE TABLE IF NOT EXISTS notifications (
    notification_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    notification_type VARCHAR(50),
    title VARCHAR(200),
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    priority ENUM('LOW', 'MEDIUM', 'HIGH', 'CRITICAL') DEFAULT 'MEDIUM',
    action_url VARCHAR(255),
    
    FOREIGN KEY (user_id) REFERENCES employees(employee_id) ON DELETE CASCADE,
    INDEX idx_user (user_id),
    INDEX idx_created_at (created_at),
    INDEX idx_is_read (is_read),
    INDEX idx_priority (priority)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='System notifications and alerts';

-- ============================================================================
-- DATABASE CONFIGURATION AND SETTINGS
-- ============================================================================

COMMIT;

-- Verify tables were created
SELECT COUNT(*) AS total_tables FROM information_schema.tables 
WHERE table_schema = 'stockflow_db' AND table_type = 'BASE TABLE';

-- Display all tables
SHOW TABLES FROM stockflow_db;

-- Set appropriate session defaults
SET SESSION autocommit = 1;

SELECT 'StockFlow DB database created successfully!' as status;
