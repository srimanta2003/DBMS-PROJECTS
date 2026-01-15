# Backup & Recovery Strategy - StockFlow DB

## Backup Strategy

### 1. Backup Types

#### Full Backup (Weekly)
```bash
#!/bin/bash
# Full backup - run every Sunday
BACKUP_DIR="/backup/stockflow"
DB_NAME="stockflow_db"
DATE=$(date +%Y%m%d_%H%M%S)

mysqldump -u root -p$MYSQL_PASSWORD \
  --single-transaction \
  --routines \
  --triggers \
  --events \
  --all-databases > $BACKUP_DIR/full_backup_$DATE.sql

echo "Full backup completed: full_backup_$DATE.sql"
```

#### Incremental Backup (Daily)
```bash
#!/bin/bash
# Incremental backup - run daily
BACKUP_DIR="/backup/stockflow"
LOG_FILE="/var/log/mysql/mysql-bin.log"

# Use binary logs for incremental backup
mysqlbinlog --read-from-remote-server \
  -u root -p$MYSQL_PASSWORD \
  $LOG_FILE > $BACKUP_DIR/incremental_$(date +%Y%m%d).sql
```

#### Differential Backup (Every 6 hours)
```bash
#!/bin/bash
# Differential backup
mysqldump -u root -p$MYSQL_PASSWORD \
  stockflow_db \
  --quick \
  --single-transaction > /backup/stockflow/diff_$(date +%Y%m%d_%H%M%S).sql
```

### 2. Backup Schedule

```
┌─────────────────────────────────────────────────┐
│          BACKUP & RECOVERY SCHEDULE              │
├─────────────────────────────────────────────────┤
│ Every 6 Hours:     Differential backup (SQL)     │
│ Daily (2:00 AM):   Full backup (SQL + Binary)    │
│ Weekly (Sunday):   Full backup + Verification    │
│ Monthly:           Full backup archived offsite  │
│ Quarterly:         Backup restoration test       │
└─────────────────────────────────────────────────┘
```

### 3. Backup Retention Policy

| Backup Type | Retention | Storage Location |
|-------------|-----------|------------------|
| Hourly | 7 days | Local NAS |
| Daily | 30 days | Local NAS |
| Weekly | 90 days | Local + Cloud |
| Monthly | 1 year | Cloud Storage |
| Yearly | Indefinite | Archive |

---

## Recovery Procedures

### 1. Point-in-Time Recovery (PITR)

#### Prerequisites
```sql
-- Enable binary logging (already enabled)
SHOW VARIABLES LIKE 'log_bin%';

-- Check binary log position
SHOW BINARY LOGS;
SHOW MASTER STATUS;
```

#### Recovery Steps
```bash
#!/bin/bash
# Point-in-time recovery

# Step 1: Restore from full backup
mysql -u root -p < /backup/stockflow/full_backup_20260101_000000.sql

# Step 2: Apply binary logs up to specific timestamp
mysqlbinlog /var/log/mysql/mysql-bin.000123 \
  --start-datetime="2026-01-10 12:00:00" \
  --stop-datetime="2026-01-10 14:30:00" | \
  mysql -u root -p stockflow_db

echo "Recovery completed to 2026-01-10 14:30:00"
```

### 2. Full Database Recovery

```bash
#!/bin/bash
# Complete database recovery

echo "Starting full recovery..."

# Step 1: Stop application
# systemctl stop application

# Step 2: Create backup of current damaged database
mysqldump stockflow_db > /backup/damaged_db.sql

# Step 3: Restore from backup
mysql -u root -p < /backup/stockflow/full_backup_20260101_000000.sql

# Step 4: Verify recovery
mysql -u root -p -e "SELECT COUNT(*) AS table_count FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA='stockflow_db';"

# Step 5: Restart application
# systemctl start application

echo "Recovery completed successfully"
```

### 3. Selective Table Recovery

```sql
-- Recover specific table from backup
-- Create temporary database
CREATE DATABASE temp_stockflow;

-- Restore from backup to temp database
-- Shell: mysql -u root -p temp_stockflow < /backup/full_backup.sql

-- Copy table from temp to production
INSERT INTO stockflow_db.products 
SELECT * FROM temp_stockflow.products
WHERE product_id > 100;

-- Verify
SELECT COUNT(*) FROM stockflow_db.products;

-- Cleanup
DROP DATABASE temp_stockflow;
```

---

## Backup Verification

### 1. Automated Backup Testing

```bash
#!/bin/bash
# Weekly backup verification script

BACKUP_FILE="/backup/stockflow/full_backup_20260101_000000.sql"
TEST_DB="test_stockflow_recovery"

echo "Starting backup verification..."

# Create test database
mysql -u root -p -e "CREATE DATABASE $TEST_DB;"

# Restore backup to test database
mysql -u root -p $TEST_DB < $BACKUP_FILE

# Verify table count
EXPECTED_TABLES=15
ACTUAL_TABLES=$(mysql -u root -p -N -e "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA='$TEST_DB';")

if [ "$ACTUAL_TABLES" -eq "$EXPECTED_TABLES" ]; then
    echo "✓ Backup verification PASSED"
    mysql -u root -p -e "DROP DATABASE $TEST_DB;"
    exit 0
else
    echo "✗ Backup verification FAILED"
    echo "Expected tables: $EXPECTED_TABLES"
    echo "Actual tables: $ACTUAL_TABLES"
    exit 1
fi
```

### 2. Backup Integrity Check

```sql
-- Check backup file integrity
SELECT 
    TABLE_NAME,
    TABLE_ROWS,
    DATA_LENGTH,
    INDEX_LENGTH,
    ROUND((DATA_LENGTH + INDEX_LENGTH) / 1024 / 1024, 2) AS size_mb
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'stockflow_db'
ORDER BY TABLE_ROWS DESC;
```

### 3. Database Consistency Check

```sql
-- Verify referential integrity
SELECT 
    'Missing supplier references' AS issue,
    COUNT(*) AS count
FROM products p
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id
WHERE p.supplier_id IS NOT NULL AND s.supplier_id IS NULL

UNION ALL

SELECT 
    'Missing category references',
    COUNT(*)
FROM products p
LEFT JOIN categories c ON p.category_id = c.category_id
WHERE c.category_id IS NULL

UNION ALL

SELECT 
    'Missing warehouse references',
    COUNT(*)
FROM orders o
LEFT JOIN warehouses w ON o.warehouse_id = w.warehouse_id
WHERE w.warehouse_id IS NULL;
```

---

## Disaster Recovery Plan

### Recovery Time Objectives (RTO)

| Scenario | RTO | Notes |
|----------|-----|-------|
| Single table corruption | 15 minutes | Selective recovery |
| Full database loss | 1 hour | From full backup |
| Server failure | 4 hours | Server replacement + restore |
| Data center failure | 24 hours | Offsite recovery |

### Recovery Priority Order

1. **Critical** (0-5 minutes): Inventory, Orders, Products
2. **High** (5-15 minutes): Warehouses, Locations, Employees
3. **Medium** (15-60 minutes): Audit logs, Notifications
4. **Low** (60+ minutes): Historical data, Archives

---

## Cloud Backup Strategy

### AWS S3 Backup Script

```bash
#!/bin/bash
# Backup to AWS S3

BACKUP_DIR="/backup/stockflow"
S3_BUCKET="s3://company-stockflow-backups"
DATE=$(date +%Y%m%d)

# Create backup
mysqldump -u root -p$MYSQL_PASSWORD stockflow_db \
  --single-transaction > $BACKUP_DIR/backup_$DATE.sql

# Compress
gzip $BACKUP_DIR/backup_$DATE.sql

# Upload to S3
aws s3 cp $BACKUP_DIR/backup_$DATE.sql.gz $S3_BUCKET/$DATE/ \
  --storage-class GLACIER

# Verify upload
aws s3api head-object --bucket company-stockflow-backups \
  --key $DATE/backup_$DATE.sql.gz

echo "Backup uploaded to S3 and archived to Glacier"
```

---

## Backup Security

### Encryption

```bash
#!/bin/bash
# Encrypt backup before upload

BACKUP_FILE="backup_$(date +%Y%m%d).sql"
ENCRYPTION_KEY="/secure/backup_key.pem"

# Create encrypted backup
gpg --encrypt --armor \
  --recipient backup@company.com \
  $BACKUP_FILE

echo "Backup encrypted: ${BACKUP_FILE}.asc"
```

### Access Control

```bash
# Set proper permissions
chmod 600 /backup/stockflow/*.sql
chmod 600 /backup/stockflow/*.sql.gz
chmod 700 /backup/stockflow/

# Restrict access
chown backup:backup /backup/stockflow
```

---

## Monitoring & Alerts

### Backup Status Monitoring

```sql
-- Create backup status table
CREATE TABLE backup_history (
    backup_id INT PRIMARY KEY AUTO_INCREMENT,
    backup_type VARCHAR(20),
    backup_date DATETIME,
    backup_size BIGINT,
    file_path VARCHAR(255),
    status VARCHAR(20),
    error_message TEXT,
    verified_date DATETIME
);
```

### Alert Configuration

```bash
#!/bin/bash
# Send alert if backup fails

if [ $BACKUP_STATUS -ne 0 ]; then
    echo "BACKUP FAILED!" | mail -s "StockFlow DB Backup Alert" admin@company.com
    
    # Log to syslog
    logger -t stockflow_backup "CRITICAL: Backup failed"
    
    # Send Slack notification
    curl -X POST -H 'Content-type: application/json' \
      --data '{"text":"🚨 StockFlow DB Backup Failed"}' \
      $SLACK_WEBHOOK_URL
fi
```

---

## Recovery Checklist

### Before Recovery
- [ ] Identify recovery point needed
- [ ] Verify backup file integrity
- [ ] Notify stakeholders
- [ ] Prepare test environment
- [ ] Document recovery steps

### During Recovery
- [ ] Stop application services
- [ ] Begin recovery from backup
- [ ] Monitor recovery progress
- [ ] Verify recovered data
- [ ] Test critical functions

### After Recovery
- [ ] Run integrity checks
- [ ] Restart application
- [ ] Monitor for issues
- [ ] Document recovery details
- [ ] Update recovery procedures
- [ ] Schedule follow-up backup

---

## Disaster Recovery Drill

### Quarterly Recovery Test

```bash
#!/bin/bash
# Quarterly recovery drill

echo "Starting Quarterly Disaster Recovery Drill..."

# 1. Select random backup
BACKUP=$(ls -t /backup/stockflow/full_backup*.sql | head -1)

# 2. Create test database
TEST_DB="dr_test_$(date +%Y%m%d_%H%M%S)"
mysql -u root -p -e "CREATE DATABASE $TEST_DB;"

# 3. Restore backup
mysql -u root -p $TEST_DB < $BACKUP

# 4. Run verification queries
mysql -u root -p $TEST_DB < /backup/verification_queries.sql

# 5. Generate report
echo "Disaster Recovery Drill Completed: $TEST_DB"
echo "Results: /backup/dr_test_$(date +%Y%m%d).log"

# 6. Cleanup
mysql -u root -p -e "DROP DATABASE $TEST_DB;"
```

---

## Backup Best Practices

✓ Store backups on separate physical storage
✓ Encrypt all backups
✓ Test recovery procedures quarterly
✓ Keep multiple backup generations
✓ Document all backup locations
✓ Monitor backup job completion
✓ Alert on backup failures
✓ Maintain backup documentation
✓ Review disaster recovery plan annually
✓ Train staff on recovery procedures

