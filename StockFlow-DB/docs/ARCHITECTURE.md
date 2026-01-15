# System Architecture - StockFlow DB

## Overview

StockFlow DB uses a **layered architecture** supporting multi-warehouse inventory management with emphasis on data consistency, performance, and scalability.

```
┌─────────────────────────────────────────────────────────┐
│           APPLICATION LAYER (Web/Mobile/API)            │
├─────────────────────────────────────────────────────────┤
│     Authentication  │  Authorization  │  Validation      │
├─────────────────────────────────────────────────────────┤
│              BUSINESS LOGIC LAYER                        │
│     (Stored Procedures, Transactions, Workflows)        │
├─────────────────────────────────────────────────────────┤
│              DATABASE LAYER (MySQL)                      │
│  ┌──────────────┬───────────────┬──────────────┐        │
│  │   Tables     │  Views/Indexes│  Triggers    │        │
│  │  (Normalized)│ (Optimized)   │ (Automated)  │        │
│  └──────────────┴───────────────┴──────────────┘        │
├─────────────────────────────────────────────────────────┤
│              STORAGE LAYER                               │
│  (InnoDB Tablespaces with Transaction Logs)             │
└─────────────────────────────────────────────────────────┘
```

---

## Tier Architecture

### 1. Presentation Tier (Not in scope)
- Web dashboard
- Mobile application
- REST API endpoints
- Report generation

### 2. Application Tier
- Business logic implementation
- Data validation
- Access control enforcement
- Transaction management
- Error handling

### 3. Database Tier (This project)
**Components:**
- **Schema**: 15 normalized tables
- **Views**: 12 pre-built views
- **Procedures**: 15 stored procedures
- **Triggers**: 15 automated triggers
- **Indexes**: 25+ strategic indexes

### 4. Storage Tier
- InnoDB storage engine
- Binary logs
- Backup storage
- Archive storage

---

## Data Flow Architecture

### Inventory Operation Flow

```
CUSTOMER ORDER
     ↓
┌─────────────────────────────────────┐
│ Order Entry (Validation Layer)      │
│ - Check product existence           │
│ - Validate quantities               │
│ - Verify warehouse location         │
└────────────┬────────────────────────┘
             ↓
┌─────────────────────────────────────┐
│ Create Order (Transaction Layer)    │
│ - INSERT orders                     │
│ - INSERT order_items                │
│ - Trigger: Reserve inventory        │
│ - Create notification               │
└────────────┬────────────────────────┘
             ↓
┌─────────────────────────────────────┐
│ Reserve Stock (Automation)          │
│ - UPDATE inventory (reserved qty)   │
│ - Trigger: Check capacity           │
│ - Trigger: Generate alert if needed │
└────────────┬────────────────────────┘
             ↓
┌─────────────────────────────────────┐
│ Create Shipment (Fulfillment)       │
│ - Record shipment details           │
│ - Generate tracking number          │
│ - Create notification for customer  │
└────────────┬────────────────────────┘
             ↓
┌─────────────────────────────────────┐
│ Delivery & Close Order              │
│ - UPDATE inventory (deduct stock)   │
│ - UPDATE order status               │
│ - Record stock movement             │
│ - Create audit entry                │
│ - Archive old records               │
└─────────────────────────────────────┘
```

---

## Component Architecture

### Core Components

```
┌──────────────────────────────────────────────────────────┐
│                    DATA LAYER                            │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  DIMENSION TABLES          TRANSACTION TABLES            │
│  ┌─────────────────┐      ┌─────────────────┐          │
│  │ Warehouses      │      │ Orders          │          │
│  │ Products        │      │ Order Items     │          │
│  │ Categories      │      │ Stock Movements │          │
│  │ Suppliers       │      │ Shipments       │          │
│  │ Employees       │      │ Price History   │          │
│  │ Locations       │      │ Inventory       │          │
│  │ Roles           │      │ Audit Logs      │          │
│  │ Notifications   │      │                 │          │
│  └─────────────────┘      └─────────────────┘          │
│                                                          │
├──────────────────────────────────────────────────────────┤
│                   PROCESSING LAYER                       │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  VIEWS                 PROCEDURES          TRIGGERS     │
│  ┌──────────────┐     ┌──────────────┐    ┌─────────┐ │
│  │ Summary      │     │ Order Mgmt   │    │ Inv.    │ │
│  │ Analytics    │     │ Stock Mgmt   │    │ Audit   │ │
│  │ Reporting    │     │ Reporting    │    │ Validate│ │
│  │ Performance  │     │ Maintenance  │    │ Update  │ │
│  └──────────────┘     └──────────────┘    └─────────┘ │
│                                                          │
├──────────────────────────────────────────────────────────┤
│                   OPTIMIZATION LAYER                     │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  25+ INDEXES            PARTITIONING    CACHING        │
│  ┌──────────────┐       ┌──────────┐    ┌──────────┐  │
│  │ Primary Keys │       │ By Date  │    │ Query    │  │
│  │ Foreign Keys │       │ By Month │    │ Results  │  │
│  │ Search Cols  │       │ By Year  │    │ Metadata │  │
│  │ Composite    │       │          │    │          │  │
│  └──────────────┘       └──────────┘    └──────────┘  │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

---

## Database Object Relationships

### Entity Relationship Diagram (Simplified)

```
                    WAREHOUSES
                        │
        ┌───────────────┼───────────────┐
        │               │               │
    LOCATIONS      EMPLOYEES        MANAGER
        │               │
    INVENTORY      ROLES
        │
        └─────────────┐
                      ↓
                  PRODUCTS
                  ┌───┬───┐
                  │   │   │
            CATEGORIES │   SUPPLIERS
                      │   │
                      │   ├─→ ORDERS (PURCHASE)
                      │   │
                      └───┤
                          │
                      ORDERS (SALES)
                          │
                    ORDER_ITEMS ←─┘
                          │
                  STOCK_MOVEMENTS
                  SHIPMENTS
                  PRICE_HISTORY
                  
                AUDIT_LOGS (logs all changes)
                NOTIFICATIONS (alerts)
```

---

## Security Architecture

### Access Control Layers

```
┌──────────────────────────────────────────────────┐
│            USER AUTHENTICATION                   │
│  (Application Layer: Username + Password)        │
└──────────────┬───────────────────────────────────┘
               ↓
┌──────────────────────────────────────────────────┐
│        ROLE ASSIGNMENT                           │
│  (Database: User → Role → Permissions)           │
│  - ADMIN (Level 100)                             │
│  - MANAGER (Level 80)                            │
│  - SUPERVISOR (Level 60)                         │
│  - STAFF (Level 40)                              │
│  - VIEWER (Level 20)                             │
└──────────────┬───────────────────────────────────┘
               ↓
┌──────────────────────────────────────────────────┐
│      PERMISSION VALIDATION                       │
│  (Database: Check if role can perform action)    │
│  - SELECT/INSERT/UPDATE/DELETE per table         │
│  - Procedure execution rights                    │
│  - Data access restrictions                      │
└──────────────┬───────────────────────────────────┘
               ↓
┌──────────────────────────────────────────────────┐
│      QUERY EXECUTION                             │
│  (Prepared Statements → SQL Injection Prevention)│
└──────────────┬───────────────────────────────────┘
               ↓
┌──────────────────────────────────────────────────┐
│      AUDIT LOGGING                               │
│  (Record: User, Action, Table, Timestamp, etc)   │
└──────────────────────────────────────────────────┘
```

---

## Performance Architecture

### Query Optimization Path

```
USER QUERY
    ↓
QUERY PARSER
    ↓
OPTIMIZER (checks indexes, execution plans)
    ↓
AVAILABLE INDEXES:
    ├─ Primary Keys (15)
    ├─ Foreign Keys (12)
    ├─ Search Columns (8)
    ├─ Composite (6)
    └─ Specialized (4+)
    ↓
EXECUTION PLAN SELECTED
    ↓
QUERY CACHE (if enabled)
    ↓
EXECUTE ON DATA
    ↓
RETURN RESULTS
    ↓
(TYPICAL: < 100ms)
```

---

## Scalability Architecture

### Horizontal Scaling Strategy

```
SINGLE SERVER (Current)
    ↓
GROWTH TO MULTIPLE SERVERS:
    ├─ Master (Write operations)
    │   ├─ Replica 1 (Read operations)
    │   ├─ Replica 2 (Read operations)
    │   └─ Replica 3 (Backups)
    │
    ├─ Sharding by Warehouse
    │   ├─ Shard 1: Warehouses 1-50
    │   ├─ Shard 2: Warehouses 51-100
    │   └─ Shard N: Warehouses N-N
    │
    └─ Caching Layer (Redis)
        ├─ Frequently accessed products
        ├─ Inventory snapshots
        └─ Supplier ratings
```

---

## Transaction Architecture

### ACID Compliance

```
ATOMIC (All or Nothing)
    ├─ START TRANSACTION
    ├─ Operation 1
    ├─ Operation 2
    ├─ Operation 3
    └─ COMMIT (all succeed) or ROLLBACK (all fail)

CONSISTENT (Data Integrity)
    ├─ Constraints enforced
    ├─ Triggers validate
    ├─ Foreign keys maintained
    └─ No anomalies possible

ISOLATED (Concurrent Safety)
    ├─ Repeatable Read isolation level
    ├─ Row-level locking
    ├─ No dirty reads
    └─ No phantom reads

DURABLE (Persistent)
    ├─ Binary logs
    ├─ Fsync on commit
    ├─ Backup copies
    └─ Recovery capability
```

---

## Monitoring Architecture

### System Monitoring Points

```
┌─ DATABASE HEALTH
│  ├─ Connection count
│  ├─ Slow query log
│  ├─ Error log
│  └─ Disk usage
│
├─ PERFORMANCE METRICS
│  ├─ Query execution time
│  ├─ Index usage
│  ├─ Lock wait time
│  └─ Memory usage
│
├─ DATA QUALITY
│  ├─ Referential integrity
│  ├─ Constraint violations
│  ├─ Data consistency checks
│  └─ Anomaly detection
│
└─ SECURITY MONITORING
   ├─ Failed login attempts
   ├─ Unauthorized access
   ├─ Privilege changes
   └─ Audit log review
```

---

## Deployment Architecture

### Development → Production Pipeline

```
DEVELOPMENT ENVIRONMENT
    ↓
TEST DATABASE (restore from backup)
    ↓
VERIFY SCHEMA & DATA
    ↓
LOAD TESTING
    ↓
SECURITY AUDIT
    ↓
PRODUCTION DEPLOYMENT
    ├─ Pre-deployment backup
    ├─ Execute scripts
    ├─ Verify changes
    ├─ Run tests
    └─ Monitor closely
```

---

## Disaster Recovery Architecture

### Recovery Strategy

```
PRIMARY FAILURE
    ↓
FAILOVER DETECTION
    ↓
ACTIVATE RECOVERY PROCEDURE
    ├─ Restore from full backup (if available)
    ├─ Apply incremental backups
    ├─ Apply binary logs to point-in-time
    └─ Verify consistency
    ↓
RESUME OPERATIONS
    ├─ Restart application
    ├─ Run validation queries
    ├─ Monitor for issues
    └─ Document incident
```

---

## Integration Points (Future)

### Planned Integrations

```
STOCKFLOW DB
    ├─→ REST API (Application interface)
    ├─→ BI Tools (Tableau, PowerBI)
    ├─→ ERP Systems (SAP, NetSuite)
    ├─→ Email Service (Notifications)
    ├─→ Message Queue (Async operations)
    ├─→ Cloud Storage (Backup)
    ├─→ Analytics Platform (Data warehouse)
    └─→ IoT Systems (Sensor data)
```

---

## Technical Stack Summary

| Layer | Technology | Details |
|-------|-----------|---------|
| Database | MySQL 8.0+ | InnoDB, ACID |
| Query Language | SQL:2016 | Standard compliant |
| Backup | mysqldump, xtrabackup | Automated |
| Monitoring | Performance Schema | Built-in |
| Caching | Query Cache | Optional Redis |
| Replication | Binary Logs | Master-slave |

---

## Architecture Decisions & Rationale

### 1. Normalization to BCNF
**Decision**: Normalize to BCNF instead of 3NF
**Rationale**: Eliminates all anomalies; performance optimized via views and indexes
**Trade-off**: More complex queries, but safer data

### 2. Trigger-Based Automation
**Decision**: Use triggers for business rules
**Rationale**: Ensures consistency; prevents circumvention by direct SQL
**Trade-off**: Harder to debug; critical path code

### 3. Strategic Indexing
**Decision**: 25+ indexes instead of minimal set
**Rationale**: Supports diverse query patterns; improves performance
**Trade-off**: Slower writes; larger storage footprint

### 4. View-Based Reporting
**Decision**: Pre-built views instead of ad-hoc queries
**Rationale**: Consistent results; easier optimization
**Trade-off**: Requires view maintenance

### 5. Stored Procedures
**Decision**: Use procedures for complex logic
**Rationale**: Encapsulates logic; reduces network round-trips
**Trade-off**: Version control complexity

---

This architecture supports:
✓ Real-time operations
✓ Historical analysis
✓ Scalability to millions of records
✓ High security and compliance
✓ Disaster recovery
✓ Performance optimization
