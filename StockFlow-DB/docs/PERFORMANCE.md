# Performance Optimization - StockFlow DB

## Indexing Strategy

### Strategic Indexes Implemented

#### 1. Primary Key Indexes (Automatic)
```
All tables have primary key indexes on:
- warehouse_id, product_id, supplier_id, employee_id, order_id, etc.
```

#### 2. Foreign Key Indexes
```
Essential for JOIN performance:
- products.category_id
- products.supplier_id
- orders.warehouse_id, supplier_id
- order_items.order_id, product_id
- inventory.product_id, location_id, warehouse_id
```

#### 3. Search Optimization Indexes
```
Index                          | Purpose
------------------------------|--------------------------------
idx_sku (products)            | Fast product lookup by SKU
idx_order_number (orders)     | Order number searches
idx_email (employees)         | Employee lookup
idx_tracking_number (shipments)| Shipment tracking
idx_zone_code (locations)     | Location searches
```

#### 4. Filtering Indexes
```
Status/Flag Columns:
- is_active (warehouses, products, employees, suppliers)
- order_status (orders)
- item_status (order_items)
- movement_type (stock_movements)
- reorder_status (inventory)
```

#### 5. Composite Indexes
```
Index                                  | Columns
---------------------------------------|------------------------------------------
idx_inventory_summary                  | (warehouse_id, product_id, quantity_on_hand)
idx_order_search                       | (order_status, order_type, order_date)
idx_movement_audit                     | (employee_id, movement_date, movement_type)
idx_product_search                     | (category_id, supplier_id, is_active)
```

#### 6. Date-Range Indexes
```
For time-based queries:
- order_date (orders)
- movement_date (stock_movements)
- ship_date (shipments)
- created_at (audit_logs)
```

---

## Query Optimization Tips

### 1. Use Views Instead of Complex Joins
```sql
-- SLOWER: Complex multi-table join
SELECT p.product_name, i.quantity_on_hand, w.warehouse_name
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN locations l ON i.location_id = l.location_id
JOIN warehouses w ON l.warehouse_id = w.warehouse_id
WHERE i.quantity_on_hand > 100;

-- FASTER: Pre-built view
SELECT product_name, quantity_on_hand, warehouse_name
FROM v_inventory_summary
WHERE quantity_on_hand > 100;
```

### 2. Avoid SELECT * in Production
```sql
-- SLOWER
SELECT * FROM products WHERE category_id = 5;

-- FASTER: Only needed columns
SELECT product_id, product_name, sku, standard_price 
FROM products WHERE category_id = 5;
```

### 3. Use LIMIT for Large Result Sets
```sql
-- Better for pagination
SELECT * FROM orders WHERE order_date > '2025-01-01'
ORDER BY order_date DESC
LIMIT 10 OFFSET 20;
```

### 4. Use EXISTS Instead of IN
```sql
-- SLOWER
SELECT * FROM products 
WHERE product_id IN (SELECT product_id FROM inventory WHERE quantity_on_hand > 50);

-- FASTER
SELECT p.* FROM products p
WHERE EXISTS (SELECT 1 FROM inventory i 
              WHERE i.product_id = p.product_id 
              AND i.quantity_on_hand > 50);
```

---

## Execution Plan Analysis

### Check Query Performance
```sql
EXPLAIN SELECT * FROM v_inventory_summary 
WHERE stock_status = 'LOW';

EXPLAIN FORMAT=JSON SELECT * FROM orders 
WHERE order_date > '2025-12-01' AND order_status = 'PENDING';
```

### Performance Metrics to Monitor
- **Rows examined**: Should be close to rows returned
- **Type**: Should be 'ref' or 'eq_ref', not 'ALL'
- **Key**: Should show index name, not NULL
- **Possible_keys**: Indexes available for the query
- **Extra**: Watch for 'Using filesort', 'Using temporary'

---

## Partitioning Strategy

### Recommended Partitioning

#### 1. Orders Table (by Date)
```sql
-- Partition orders by year
ALTER TABLE orders PARTITION BY RANGE (YEAR(order_date)) (
    PARTITION p2023 VALUES LESS THAN (2024),
    PARTITION p2024 VALUES LESS THAN (2025),
    PARTITION p2025 VALUES LESS THAN (2026),
    PARTITION pmax VALUES LESS THAN MAXVALUE
);
```

#### 2. Stock Movements Table (by Date)
```sql
-- Partition movements by quarter
ALTER TABLE stock_movements PARTITION BY RANGE (QUARTER(movement_date)) (
    PARTITION q1 VALUES LESS THAN (2),
    PARTITION q2 VALUES LESS THAN (3),
    PARTITION q3 VALUES LESS THAN (4),
    PARTITION q4 VALUES LESS THAN (5)
);
```

#### 3. Audit Logs Table (by Month)
```sql
-- Partition audit logs monthly for easy archival
ALTER TABLE audit_logs PARTITION BY RANGE (YEAR_MONTH(timestamp)) (
    PARTITION p202501 VALUES LESS THAN (202502),
    PARTITION p202502 VALUES LESS THAN (202503),
    PARTITION pmax VALUES LESS THAN MAXVALUE
);
```

---

## Connection Pooling

### Recommended Settings
```ini
# my.cnf configuration
[mysqld]
max_connections = 200
max_user_connections = 50
connect_timeout = 10
wait_timeout = 28800
interactive_timeout = 28800
max_allowed_packet = 256M
```

---

## Caching Strategy

### Query Result Caching
```sql
-- Enable query cache
SET GLOBAL query_cache_type = 1;
SET GLOBAL query_cache_size = 268435456; -- 256MB

-- Check cache status
SHOW STATUS LIKE 'Qcache%';
```

### Cache-Friendly Queries
1. Predictable and repeated
2. Same parameters each time
3. Result set not too large
4. Data changes infrequently

---

## Table Optimization

### Regular Maintenance
```sql
-- Analyze table statistics
ANALYZE TABLE products;
ANALYZE TABLE orders;
ANALYZE TABLE inventory;

-- Optimize tables
OPTIMIZE TABLE orders;
OPTIMIZE TABLE stock_movements;
OPTIMIZE TABLE audit_logs;

-- Check table integrity
CHECK TABLE products;
CHECK TABLE inventory;
```

### Identify Fragmented Tables
```sql
SELECT 
    OBJECT_SCHEMA,
    OBJECT_NAME,
    ROUND(DATA_FREE / 1024 / 1024, 2) AS fragmentation_mb
FROM INFORMATION_SCHEMA.INNODB_TABLESPACES_BRIEF
WHERE FILE_SIZE > DATA_FREE AND DATA_FREE > 0
ORDER BY fragmentation_mb DESC;
```

---

## Slow Query Logging

### Enable Slow Query Log
```sql
-- Check status
SHOW VARIABLES LIKE 'slow_query_log%';

-- Enable temporarily
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 2; -- Queries over 2 seconds

-- Check slow logs
SELECT * FROM mysql.slow_log 
ORDER BY start_time DESC LIMIT 20;
```

### Monitor Query Performance
```sql
-- Find slowest queries
SELECT 
    query_time,
    rows_sent,
    rows_examined,
    sql_text
FROM mysql.slow_log
ORDER BY query_time DESC
LIMIT 10;
```

---

## Resource Monitoring

### Monitor Database Size
```sql
SELECT 
    TABLE_SCHEMA,
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS size_mb
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'stockflow_db'
GROUP BY TABLE_SCHEMA;
```

### Monitor Table Sizes
```sql
SELECT 
    TABLE_NAME,
    ROUND(((data_length + index_length) / 1024 / 1024), 2) AS size_mb,
    TABLE_ROWS
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'stockflow_db'
ORDER BY (data_length + index_length) DESC;
```

### Monitor Index Usage
```sql
SELECT 
    OBJECT_SCHEMA,
    OBJECT_NAME,
    INDEX_NAME,
    COUNT_READ,
    COUNT_WRITE,
    COUNT_DELETE,
    COUNT_UPDATE
FROM PERFORMANCE_SCHEMA.TABLE_IO_WAITS_SUMMARY_BY_INDEX_USAGE
WHERE OBJECT_SCHEMA = 'stockflow_db'
ORDER BY COUNT_READ DESC;
```

---

## Performance Benchmarks

### Expected Query Response Times
| Query Type | Expected Time | Notes |
|-----------|---------------|-------|
| Single row lookup | < 5ms | By primary key |
| Index-based search | 5-20ms | By indexed column |
| Join 2-3 tables | 20-50ms | With indexes |
| Aggregation | 50-200ms | Depends on data volume |
| Complex report | 200-1000ms | Multiple joins + aggregations |

### Data Volume Limits (with proper indexing)
- Products: 100,000+
- Orders: 1,000,000+
- Order Items: 5,000,000+
- Stock Movements: 10,000,000+
- Audit Logs: 50,000,000+

---

## Optimization Checklist

- [ ] All foreign keys are indexed
- [ ] Composite indexes created for common queries
- [ ] Unused indexes removed
- [ ] Statistics updated (ANALYZE TABLE)
- [ ] Slow query log enabled
- [ ] Query cache configured
- [ ] Partitioning strategy implemented
- [ ] Connection pooling configured
- [ ] Regular OPTIMIZE TABLE scheduled
- [ ] Database size monitored
- [ ] Index usage monitored
- [ ] Query execution plans reviewed

