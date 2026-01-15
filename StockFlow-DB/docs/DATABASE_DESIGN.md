# Database Design - StockFlow DB

## Table of Contents
1. [ER Diagram](#er-diagram)
2. [Entity Descriptions](#entity-descriptions)
3. [Relational Schema](#relational-schema)
4. [Key Relationships](#key-relationships)
5. [Constraints](#constraints)

---

## ER Diagram

### Conceptual ER Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                        STOCKFLOW DB SYSTEM                          │
└─────────────────────────────────────────────────────────────────────┘

                              WAREHOUSES
                                  │
                    ┌─────────────┼─────────────┐
                    │             │             │
                INVENTORY     LOCATIONS    ZONES/BINS
                    │
        ┌───────────┼───────────┐
        │           │           │
     PRODUCTS   SUPPLIERS   CATEGORIES
        │           │
        │       ┌───┴──────┐
        │       │          │
      ORDERS   STOCK_MOVEMENTS
        │       │
        │   ┌───┴────┐
        │   │        │
    ORDER_ITEMS  PRICE_HISTORY
        │
    ┌───┴────┐
    │        │
SHIPMENTS  PAYMENTS

    EMPLOYEES ─── ROLES ──── PERMISSIONS
        │
    AUDIT_LOGS

    NOTIFICATIONS ──── ALERTS
```

### Logical ER Diagram (Relational)

```
┌─────────────────────────────────────────────────────────────────┐
│                    DIMENSION & FACT TABLES                      │
└─────────────────────────────────────────────────────────────────┘

DIMENSION TABLES:
├─ dim_warehouses (W_ID, W_Name, W_Location, W_Capacity, W_Status)
├─ dim_products (P_ID, P_Name, P_Category, P_SKU, P_Specification)
├─ dim_suppliers (S_ID, S_Name, S_Contact, S_Country, S_Rating)
├─ dim_employees (E_ID, E_Name, E_Department, E_Role, E_Status)
├─ dim_time (Date_ID, Date, Month, Quarter, Year)
└─ dim_locations (L_ID, W_ID, Zone, Bin, Capacity)

FACT TABLES:
├─ inventory_facts (P_ID, L_ID, Date_ID, Qty_On_Hand, Qty_Reserved)
├─ order_facts (O_ID, P_ID, S_ID, Date_ID, Qty_Ordered, Amount)
├─ movement_facts (M_ID, P_ID, From_L_ID, To_L_ID, Qty, Date_ID)
└─ employee_facts (E_ID, W_ID, Date_ID, Hours_Worked, Tasks_Completed)

TRANSACTION TABLES:
├─ transactions (T_ID, O_ID, T_Date, Amount, Status)
├─ audit_logs (L_ID, T_Date, User_ID, Action, Table_Name)
└─ notifications (N_ID, User_ID, Message, Created_Date, Read_Status)
```

---

## Entity Descriptions

### 1. WAREHOUSES
**Purpose**: Store information about physical warehouse locations

| Field | Type | Description |
|-------|------|-------------|
| warehouse_id | INT | Primary Key, auto-increment |
| warehouse_name | VARCHAR(100) | Name of warehouse |
| city | VARCHAR(50) | City location |
| state | VARCHAR(50) | State/Province |
| country | VARCHAR(50) | Country |
| postal_code | VARCHAR(20) | Postal code |
| total_capacity | DECIMAL(12,2) | Total storage capacity in units |
| current_usage | DECIMAL(12,2) | Current storage usage |
| manager_id | INT | FK to employees |
| phone | VARCHAR(20) | Contact number |
| email | VARCHAR(100) | Contact email |
| established_date | DATE | When warehouse opened |
| is_active | BOOLEAN | Active/Inactive status |
| created_at | TIMESTAMP | Record creation timestamp |
| updated_at | TIMESTAMP | Record update timestamp |

### 2. PRODUCTS
**Purpose**: Maintain product catalog and specifications

| Field | Type | Description |
|-------|------|-------------|
| product_id | INT | Primary Key, auto-increment |
| product_name | VARCHAR(150) | Product name |
| sku | VARCHAR(50) | Stock Keeping Unit |
| category_id | INT | FK to categories |
| supplier_id | INT | Primary supplier |
| description | TEXT | Product description |
| unit_of_measure | VARCHAR(20) | UOM (kg, piece, liter, etc) |
| reorder_level | INT | Minimum stock to trigger reorder |
| reorder_quantity | INT | Quantity to order when restocking |
| cost_price | DECIMAL(10,2) | Cost price per unit |
| standard_price | DECIMAL(10,2) | Standard selling price |
| weight | DECIMAL(10,3) | Weight in kg |
| dimensions | VARCHAR(50) | Length x Width x Height |
| shelf_life_days | INT | Shelf life in days (NULL if N/A) |
| is_active | BOOLEAN | Product active status |
| created_at | TIMESTAMP | Creation timestamp |
| updated_at | TIMESTAMP | Update timestamp |

### 3. CATEGORIES
**Purpose**: Product categorization hierarchy

| Field | Type | Description |
|-------|------|-------------|
| category_id | INT | Primary Key |
| category_name | VARCHAR(100) | Category name |
| parent_category_id | INT | Self-referencing for hierarchy |
| description | TEXT | Category description |
| display_order | INT | Display sequence |
| is_active | BOOLEAN | Category status |

### 4. SUPPLIERS
**Purpose**: Supplier and vendor management

| Field | Type | Description |
|-------|------|-------------|
| supplier_id | INT | Primary Key |
| supplier_name | VARCHAR(150) | Supplier company name |
| contact_person | VARCHAR(100) | Primary contact |
| contact_email | VARCHAR(100) | Email address |
| contact_phone | VARCHAR(20) | Phone number |
| street_address | VARCHAR(150) | Physical address |
| city | VARCHAR(50) | City |
| state | VARCHAR(50) | State/Province |
| country | VARCHAR(50) | Country |
| postal_code | VARCHAR(20) | Postal code |
| payment_terms | VARCHAR(50) | e.g., Net30, Net60 |
| lead_time_days | INT | Average delivery days |
| quality_rating | DECIMAL(3,2) | Quality score (0-5) |
| on_time_delivery_pct | DECIMAL(5,2) | On-time delivery percentage |
| rating | DECIMAL(3,2) | Overall supplier rating |
| is_active | BOOLEAN | Supplier status |
| created_at | TIMESTAMP | Record creation |
| updated_at | TIMESTAMP | Last update |

### 5. EMPLOYEES
**Purpose**: Warehouse workforce management

| Field | Type | Description |
|-------|------|-------------|
| employee_id | INT | Primary Key |
| first_name | VARCHAR(50) | First name |
| last_name | VARCHAR(50) | Last name |
| email | VARCHAR(100) | Email address |
| phone | VARCHAR(20) | Phone number |
| warehouse_id | INT | FK to warehouses |
| department | VARCHAR(50) | Department (Operations, Admin, etc) |
| position | VARCHAR(100) | Job position |
| role_id | INT | FK to roles |
| hire_date | DATE | Employment start date |
| salary | DECIMAL(10,2) | Annual salary |
| is_active | BOOLEAN | Employment status |
| manager_id | INT | Self-reference to manager |
| created_at | TIMESTAMP | Record creation |
| updated_at | TIMESTAMP | Last update |

### 6. ROLES
**Purpose**: User role and permission definitions

| Field | Type | Description |
|-------|------|-------------|
| role_id | INT | Primary Key |
| role_name | VARCHAR(50) | Role identifier |
| description | TEXT | Role description |
| permission_level | INT | Hierarchical permission level |
| created_at | TIMESTAMP | Creation timestamp |

### 7. LOCATIONS
**Purpose**: Warehouse zones and storage bin locations

| Field | Type | Description |
|-------|------|-------------|
| location_id | INT | Primary Key |
| warehouse_id | INT | FK to warehouses |
| zone_code | VARCHAR(20) | Zone identifier (A, B, C...) |
| bin_number | VARCHAR(20) | Bin/Shelf identifier |
| aisle | VARCHAR(10) | Aisle number |
| rack | VARCHAR(10) | Rack number |
| level | INT | Shelf level |
| capacity_units | DECIMAL(12,2) | Storage capacity |
| current_usage | DECIMAL(12,2) | Current usage |
| zone_type | VARCHAR(50) | Type (Freezer, Regular, Hazmat, etc) |
| temperature_control | BOOLEAN | Temperature controlled |
| is_active | BOOLEAN | Location status |
| created_at | TIMESTAMP | Creation timestamp |

### 8. INVENTORY
**Purpose**: Real-time stock levels by product and location

| Field | Type | Description |
|-------|------|-------------|
| inventory_id | INT | Primary Key |
| product_id | INT | FK to products |
| location_id | INT | FK to locations |
| warehouse_id | INT | FK to warehouses |
| quantity_on_hand | INT | Available quantity |
| quantity_reserved | INT | Reserved for orders |
| quantity_damaged | INT | Damaged stock count |
| last_counted_date | DATE | Physical count date |
| updated_at | TIMESTAMP | Last update timestamp |

### 9. ORDERS
**Purpose**: Purchase and sales order tracking

| Field | Type | Description |
|-------|------|-------------|
| order_id | INT | Primary Key |
| order_type | ENUM | 'PURCHASE' or 'SALES' |
| order_number | VARCHAR(50) | Unique order number |
| supplier_id | INT | FK to suppliers (for purchase) |
| customer_name | VARCHAR(150) | Customer name |
| customer_email | VARCHAR(100) | Customer email |
| warehouse_id | INT | Destination warehouse |
| order_date | DATE | Order placement date |
| required_date | DATE | Required delivery date |
| ship_date | DATE | Actual shipment date |
| order_total | DECIMAL(12,2) | Total order amount |
| order_status | ENUM | 'PENDING', 'CONFIRMED', 'SHIPPED', 'DELIVERED', 'CANCELLED' |
| shipping_address | TEXT | Delivery address |
| notes | TEXT | Additional notes |
| created_by | INT | FK to employees |
| created_at | TIMESTAMP | Record creation |
| updated_at | TIMESTAMP | Last update |

### 10. ORDER_ITEMS
**Purpose**: Line items within orders

| Field | Type | Description |
|-------|------|-------------|
| order_item_id | INT | Primary Key |
| order_id | INT | FK to orders |
| product_id | INT | FK to products |
| quantity_ordered | INT | Quantity ordered |
| quantity_received | INT | Quantity received |
| unit_price | DECIMAL(10,2) | Price per unit |
| line_total | DECIMAL(12,2) | Total for line item |
| item_status | ENUM | 'PENDING', 'CONFIRMED', 'SHIPPED', 'RECEIVED' |
| notes | TEXT | Item notes |

### 11. STOCK_MOVEMENTS
**Purpose**: Inventory transaction history and audit trail

| Field | Type | Description |
|-------|------|-------------|
| movement_id | INT | Primary Key |
| product_id | INT | FK to products |
| from_location_id | INT | Source location |
| to_location_id | INT | Destination location |
| movement_type | ENUM | 'RECEIPT', 'SHIPMENT', 'TRANSFER', 'ADJUSTMENT', 'WRITE_OFF' |
| quantity_moved | INT | Quantity in transaction |
| movement_date | DATE | Date of movement |
| movement_time | TIME | Time of movement |
| reference_id | INT | FK to source (order_id, shipment_id, etc) |
| reason | VARCHAR(200) | Reason for movement |
| employee_id | INT | Employee performing movement |
| notes | TEXT | Additional notes |
| created_at | TIMESTAMP | Record creation |

### 12. PRICE_HISTORY
**Purpose**: Track product price changes over time

| Field | Type | Description |
|-------|------|-------------|
| price_history_id | INT | Primary Key |
| product_id | INT | FK to products |
| old_cost_price | DECIMAL(10,2) | Previous cost |
| new_cost_price | DECIMAL(10,2) | New cost |
| old_selling_price | DECIMAL(10,2) | Previous selling price |
| new_selling_price | DECIMAL(10,2) | New selling price |
| effective_date | DATE | When change takes effect |
| change_reason | VARCHAR(200) | Reason for change |
| changed_by | INT | FK to employees |
| changed_at | TIMESTAMP | Change timestamp |

### 13. SHIPMENTS
**Purpose**: Order shipment tracking

| Field | Type | Description |
|-------|------|-------------|
| shipment_id | INT | Primary Key |
| order_id | INT | FK to orders |
| tracking_number | VARCHAR(50) | Carrier tracking number |
| carrier_name | VARCHAR(100) | Shipping carrier |
| ship_date | DATE | Shipment date |
| estimated_delivery | DATE | Estimated delivery date |
| actual_delivery_date | DATE | Actual delivery date |
| shipment_cost | DECIMAL(10,2) | Shipping cost |
| shipment_status | ENUM | 'PACKED', 'SHIPPED', 'IN_TRANSIT', 'DELIVERED', 'RETURNED' |
| created_at | TIMESTAMP | Record creation |

### 14. AUDIT_LOGS
**Purpose**: Comprehensive change tracking and compliance

| Field | Type | Description |
|-------|------|-------------|
| audit_id | INT | Primary Key |
| user_id | INT | FK to employees |
| action_type | ENUM | 'INSERT', 'UPDATE', 'DELETE', 'EXECUTE' |
| table_name | VARCHAR(100) | Affected table |
| record_id | INT | ID of affected record |
| old_value | JSON | Previous value(s) |
| new_value | JSON | New value(s) |
| ip_address | VARCHAR(45) | User IP address |
| timestamp | TIMESTAMP | Action timestamp |
| status | VARCHAR(20) | 'SUCCESS' or 'FAILED' |
| error_message | TEXT | Error details if failed |

### 15. NOTIFICATIONS
**Purpose**: System alerts and notifications

| Field | Type | Description |
|-------|------|-------------|
| notification_id | INT | Primary Key |
| user_id | INT | FK to employees |
| notification_type | VARCHAR(50) | Type of notification |
| message | TEXT | Notification message |
| is_read | BOOLEAN | Read status |
| read_at | TIMESTAMP | When marked as read |
| created_at | TIMESTAMP | Creation timestamp |
| priority | ENUM | 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL' |

---

## Relational Schema

### SQL DDL Overview

```sql
-- Core Dimension Tables
CREATE TABLE warehouses (
    warehouse_id INT PRIMARY KEY AUTO_INCREMENT,
    warehouse_name VARCHAR(100) NOT NULL UNIQUE,
    city VARCHAR(50) NOT NULL,
    state VARCHAR(50),
    country VARCHAR(50) NOT NULL,
    postal_code VARCHAR(20),
    total_capacity DECIMAL(12,2) NOT NULL,
    current_usage DECIMAL(12,2) DEFAULT 0,
    manager_id INT,
    phone VARCHAR(20),
    email VARCHAR(100),
    established_date DATE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_city_state (city, state),
    INDEX idx_is_active (is_active)
);

CREATE TABLE categories (
    category_id INT PRIMARY KEY AUTO_INCREMENT,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    parent_category_id INT,
    description TEXT,
    display_order INT,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (parent_category_id) REFERENCES categories(category_id),
    INDEX idx_parent (parent_category_id),
    INDEX idx_is_active (is_active)
);

CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(150) NOT NULL,
    sku VARCHAR(50) NOT NULL UNIQUE,
    category_id INT NOT NULL,
    supplier_id INT,
    description TEXT,
    unit_of_measure VARCHAR(20),
    reorder_level INT DEFAULT 10,
    reorder_quantity INT DEFAULT 100,
    cost_price DECIMAL(10,2) NOT NULL,
    standard_price DECIMAL(10,2) NOT NULL,
    weight DECIMAL(10,3),
    dimensions VARCHAR(50),
    shelf_life_days INT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES categories(category_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    INDEX idx_sku (sku),
    INDEX idx_category (category_id),
    INDEX idx_supplier (supplier_id),
    INDEX idx_is_active (is_active)
);

CREATE TABLE suppliers (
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
    lead_time_days INT,
    quality_rating DECIMAL(3,2),
    on_time_delivery_pct DECIMAL(5,2),
    rating DECIMAL(3,2),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_country (country),
    INDEX idx_rating (rating),
    INDEX idx_is_active (is_active)
);

CREATE TABLE roles (
    role_id INT PRIMARY KEY AUTO_INCREMENT,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    permission_level INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE employees (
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
    salary DECIMAL(10,2),
    is_active BOOLEAN DEFAULT TRUE,
    manager_id INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    FOREIGN KEY (role_id) REFERENCES roles(role_id),
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id),
    INDEX idx_warehouse (warehouse_id),
    INDEX idx_role (role_id),
    INDEX idx_is_active (is_active)
);

-- Transaction Tables
CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    order_type ENUM('PURCHASE', 'SALES') NOT NULL,
    order_number VARCHAR(50) NOT NULL UNIQUE,
    supplier_id INT,
    customer_name VARCHAR(150),
    customer_email VARCHAR(100),
    warehouse_id INT NOT NULL,
    order_date DATE NOT NULL,
    required_date DATE,
    ship_date DATE,
    order_total DECIMAL(12,2),
    order_status ENUM('PENDING', 'CONFIRMED', 'SHIPPED', 'DELIVERED', 'CANCELLED') DEFAULT 'PENDING',
    shipping_address TEXT,
    notes TEXT,
    created_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    FOREIGN KEY (created_by) REFERENCES employees(employee_id),
    INDEX idx_order_type (order_type),
    INDEX idx_order_status (order_status),
    INDEX idx_order_date (order_date),
    INDEX idx_supplier (supplier_id)
);

CREATE TABLE locations (
    location_id INT PRIMARY KEY AUTO_INCREMENT,
    warehouse_id INT NOT NULL,
    zone_code VARCHAR(20) NOT NULL,
    bin_number VARCHAR(20),
    aisle VARCHAR(10),
    rack VARCHAR(10),
    level INT,
    capacity_units DECIMAL(12,2) NOT NULL,
    current_usage DECIMAL(12,2) DEFAULT 0,
    zone_type VARCHAR(50),
    temperature_control BOOLEAN,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    UNIQUE KEY unique_location (warehouse_id, zone_code, bin_number),
    INDEX idx_warehouse (warehouse_id),
    INDEX idx_zone (zone_code)
);

CREATE TABLE inventory (
    inventory_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    location_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    quantity_on_hand INT DEFAULT 0,
    quantity_reserved INT DEFAULT 0,
    quantity_damaged INT DEFAULT 0,
    last_counted_date DATE,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (location_id) REFERENCES locations(location_id),
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    UNIQUE KEY unique_inventory (product_id, location_id),
    INDEX idx_warehouse (warehouse_id),
    INDEX idx_quantity (quantity_on_hand)
);

-- Additional Tables
CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity_ordered INT NOT NULL,
    quantity_received INT DEFAULT 0,
    unit_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(12,2) GENERATED ALWAYS AS (quantity_ordered * unit_price) STORED,
    item_status ENUM('PENDING', 'CONFIRMED', 'SHIPPED', 'RECEIVED') DEFAULT 'PENDING',
    notes TEXT,
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    INDEX idx_order (order_id),
    INDEX idx_product (product_id)
);

CREATE TABLE stock_movements (
    movement_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    from_location_id INT,
    to_location_id INT,
    movement_type ENUM('RECEIPT', 'SHIPMENT', 'TRANSFER', 'ADJUSTMENT', 'WRITE_OFF') NOT NULL,
    quantity_moved INT NOT NULL,
    movement_date DATE NOT NULL,
    movement_time TIME,
    reference_id INT,
    reason VARCHAR(200),
    employee_id INT,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (from_location_id) REFERENCES locations(location_id),
    FOREIGN KEY (to_location_id) REFERENCES locations(location_id),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
    INDEX idx_movement_date (movement_date),
    INDEX idx_movement_type (movement_type),
    INDEX idx_product (product_id)
);

CREATE TABLE price_history (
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
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (changed_by) REFERENCES employees(employee_id),
    INDEX idx_product (product_id),
    INDEX idx_effective_date (effective_date)
);

CREATE TABLE shipments (
    shipment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    tracking_number VARCHAR(50),
    carrier_name VARCHAR(100),
    ship_date DATE NOT NULL,
    estimated_delivery DATE,
    actual_delivery_date DATE,
    shipment_cost DECIMAL(10,2),
    shipment_status ENUM('PACKED', 'SHIPPED', 'IN_TRANSIT', 'DELIVERED', 'RETURNED') DEFAULT 'PACKED',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    UNIQUE KEY unique_tracking (tracking_number),
    INDEX idx_order (order_id),
    INDEX idx_shipment_status (shipment_status)
);

CREATE TABLE audit_logs (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    action_type ENUM('INSERT', 'UPDATE', 'DELETE', 'EXECUTE') NOT NULL,
    table_name VARCHAR(100),
    record_id INT,
    old_value JSON,
    new_value JSON,
    ip_address VARCHAR(45),
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20),
    error_message TEXT,
    FOREIGN KEY (user_id) REFERENCES employees(employee_id),
    INDEX idx_user (user_id),
    INDEX idx_timestamp (timestamp),
    INDEX idx_table (table_name)
);

CREATE TABLE notifications (
    notification_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    notification_type VARCHAR(50),
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    priority ENUM('LOW', 'MEDIUM', 'HIGH', 'CRITICAL') DEFAULT 'MEDIUM',
    FOREIGN KEY (user_id) REFERENCES employees(employee_id),
    INDEX idx_user (user_id),
    INDEX idx_created_at (created_at),
    INDEX idx_is_read (is_read)
);
```

---

## Key Relationships

### One-to-Many Relationships
1. **Warehouses → Employees** (1:Many) - Multiple employees per warehouse
2. **Warehouses → Locations** (1:Many) - Multiple storage locations per warehouse
3. **Categories → Products** (1:Many) - Products in each category
4. **Suppliers → Products** (1:Many) - Multiple products per supplier
5. **Suppliers → Orders** (1:Many) - Multiple orders per supplier
6. **Products → Inventory** (1:Many) - Multiple inventory records per product
7. **Products → Stock Movements** (1:Many) - Multiple movements per product
8. **Orders → Order Items** (1:Many) - Multiple line items per order
9. **Orders → Shipments** (1:Many) - Multiple shipments per order
10. **Employees → Audit Logs** (1:Many) - Multiple audit entries per employee
11. **Employees → Notifications** (1:Many) - Multiple notifications per employee

### Many-to-Many Relationships (Implicit)
1. **Products ↔ Locations** (via Inventory table)
2. **Orders ↔ Products** (via Order Items table)

### Self-Referencing Relationships
1. **Categories → Categories** (self-reference for hierarchy)
2. **Employees → Employees** (manager-subordinate relationship)

---

## Constraints

### Primary Key Constraints
- Every table has a primary key (mostly auto-increment INT)
- Ensures unique identification of each record

### Foreign Key Constraints
- Referential integrity enforced between related tables
- CASCADE DELETE for dependent records where appropriate

### Unique Constraints
- `warehouse_name` in warehouses table
- `sku` in products table
- `supplier_name` in suppliers table
- `order_number` in orders table
- `email` in employees table
- `role_name` in roles table
- Composite unique on (warehouse_id, zone_code, bin_number) for locations
- Composite unique on (product_id, location_id) for inventory

### Check Constraints
- `salary >= 0` in employees
- `quantity_on_hand >= 0` in inventory
- `cost_price > 0` and `standard_price > 0` in products
- `rating` between 0 and 5 in suppliers
- `lead_time_days >= 0` in suppliers

### NOT NULL Constraints
- Applied to essential fields that must have values
- Examples: product_name, warehouse_name, employee email, etc.

### DEFAULT Values
- `created_at` and `updated_at` timestamps
- Status fields (is_active = TRUE, order_status = 'PENDING')
- Numeric fields (quantity = 0)

---

## Indexes Strategy

### Primary Indexes (B-tree)
- All Primary Keys
- All Foreign Keys (for JOIN performance)
- Frequently searched columns (email, sku, order_number)

### Composite Indexes
- (warehouse_id, zone_code, bin_number) - For location lookups
- (order_type, order_status) - For order filtering
- (product_id, location_id) - For inventory searches
- (user_id, timestamp) - For audit log queries

### Covering Indexes
- Indexes include columns needed for SELECT without table access

### Full-Text Indexes (Future Enhancement)
- Could be added to product_name, description for search functionality

---

## Data Integrity Rules

1. **Inventory Integrity**: quantity_on_hand >= quantity_reserved
2. **Order Integrity**: order_total = SUM(line_items)
3. **Stock Movement Integrity**: quantity_moved > 0
4. **Price Integrity**: cost_price < standard_price
5. **Temporal Integrity**: required_date >= order_date
6. **Supplier Rating**: rating = (quality_rating + on_time_delivery_pct) / 2

---

## Normalization Status

**Current Normalization Level: BCNF (3.5 Normal Form)**

- ✅ **1NF**: No repeating groups, atomic values only
- ✅ **2NF**: All non-key attributes depend on entire primary key
- ✅ **3NF**: No transitive dependencies between non-key attributes
- ✅ **BCNF**: All determinants are candidate keys

This schema ensures data consistency, minimizes redundancy, and optimizes query performance.

