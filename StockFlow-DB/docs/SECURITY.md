# Security Implementation - StockFlow DB

## Role-Based Access Control (RBAC)

### 1. Role Hierarchy

```
┌─────────────────────────────────────────────────────┐
│                  ADMIN (Level 100)                  │
│         Full system access and configuration         │
└─────────────────────────────────────────────────────┘
         │
         ├── MANAGER (Level 80)
         │   └── Warehouse operations management
         │
         ├── SUPERVISOR (Level 60)
         │   └── Staff supervision and monitoring
         │
         ├── STAFF (Level 40)
         │   └── Daily operations and transactions
         │
         └── VIEWER (Level 20)
             └── Read-only access for reports
```

### 2. Permission Matrix

| Operation | Admin | Manager | Supervisor | Staff | Viewer |
|-----------|-------|---------|------------|-------|--------|
| Create Warehouse | ✓ | ✗ | ✗ | ✗ | ✗ |
| Manage Orders | ✓ | ✓ | ✗ | ✓ | ✗ |
| Create Purchase Order | ✓ | ✓ | ✗ | ✓ | ✗ |
| Record Stock Movement | ✓ | ✓ | ✓ | ✓ | ✗ |
| View Reports | ✓ | ✓ | ✓ | ✓ | ✓ |
| Modify Prices | ✓ | ✗ | ✗ | ✗ | ✗ |
| Manage Users | ✓ | ✗ | ✗ | ✗ | ✗ |
| View Audit Logs | ✓ | ✓ | ✗ | ✗ | ✗ |

---

## SQL Injection Prevention

### Vulnerable Code (AVOID)

```sql
-- UNSAFE: Concatenation creates SQL injection risk
SELECT * FROM products WHERE sku = '" . $sku . "'
```

### Secure Implementation (RECOMMENDED)

```sql
-- SAFE: Using parameterized queries
PREPARE stmt FROM 'SELECT * FROM products WHERE sku = ?';
SET @sku = 'LAPTOP-001';
EXECUTE stmt USING @sku;
DEALLOCATE PREPARE stmt;
```

### Prevention Techniques

1. **Parameterized Queries**: Always use prepared statements
2. **Input Validation**: Validate and sanitize all user input
3. **Least Privilege**: Database users have minimal required permissions
4. **Error Handling**: Generic error messages (don't expose schema)
5. **Stored Procedures**: Use for complex operations

---

## Database User Security

### Creating Secure User Accounts

```sql
-- Admin User
CREATE USER 'admin_user'@'localhost' IDENTIFIED BY 'SecurePassword123!';
GRANT ALL PRIVILEGES ON stockflow_db.* TO 'admin_user'@'localhost';

-- Application User (limited privileges)
CREATE USER 'app_user'@'localhost' IDENTIFIED BY 'AppPassword456!';
GRANT SELECT, INSERT, UPDATE ON stockflow_db.* TO 'app_user'@'localhost';

-- Reporting User (read-only)
CREATE USER 'report_user'@'localhost' IDENTIFIED BY 'ReportPass789!';
GRANT SELECT ON stockflow_db.* TO 'report_user'@'localhost';

-- Backup User
CREATE USER 'backup_user'@'localhost' IDENTIFIED BY 'BackupPass101!';
GRANT SELECT, LOCK TABLES ON stockflow_db.* TO 'backup_user'@'localhost';

FLUSH PRIVILEGES;
```

### Password Policy Requirements

- **Minimum Length**: 12 characters
- **Complexity**: Uppercase, lowercase, numbers, special characters
- **History**: Cannot reuse last 5 passwords
- **Expiration**: 90 days

---

## Encryption Best Practices

### Data Encryption in Transit

```sql
-- Enable SSL for connections
CREATE USER 'secure_user'@'localhost' IDENTIFIED BY 'SecurePass123!';
GRANT ALL ON stockflow_db.* TO 'secure_user'@'localhost' REQUIRE SSL;
```

### Data Encryption at Rest

Sensitive fields to encrypt:
- `employees.salary`
- `suppliers.bank_details` (if added)
- `employees.email` (for privacy compliance)

```sql
-- Encryption example using AES
INSERT INTO employees (first_name, last_name, email, salary)
VALUES ('John', 'Doe', AES_ENCRYPT('john@example.com', 'encryption_key'), 
        AES_ENCRYPT('50000', 'encryption_key'));
```

---

## Audit Logging

### Automatically Tracked Actions

All changes logged in `audit_logs` table:
- INSERT operations
- UPDATE operations
- DELETE operations
- Stored procedure executions
- Failed login attempts

### Sample Audit Query

```sql
SELECT * FROM v_audit_summary
WHERE audit_date BETWEEN DATE_SUB(CURDATE(), INTERVAL 7 DAY) AND CURDATE()
ORDER BY audit_date DESC;
```

---

## Data Masking

For sensitive data in reports:

```sql
-- Mask email addresses
SELECT 
    CONCAT(SUBSTR(email, 1, 2), '***@', SUBSTR(email, INSTR(email, '@')+1)) AS masked_email,
    CONCAT('***', SUBSTR(salary, -2)) AS masked_salary
FROM employees;
```

---

## Compliance Standards

### GDPR Compliance
- Right to Access: All user data can be exported
- Right to Deletion: Data deletion procedures documented
- Data Minimization: Only necessary data stored
- Encryption: Sensitive data encrypted

### SOC 2 Compliance
- ✓ Access control via RBAC
- ✓ Audit logging of all activities
- ✓ Encryption of sensitive data
- ✓ Regular backups and recovery testing
- ✓ Change management procedures

### PCI DSS (if handling payments)
- Never log payment card data
- Encrypt all payment information
- Access restricted to authorized personnel only

---

## Security Checklist

- [ ] All users have strong passwords (12+ characters)
- [ ] SSL/TLS enabled for all connections
- [ ] Regular password expiration enforced
- [ ] Unused user accounts removed
- [ ] Principle of least privilege implemented
- [ ] Audit logs reviewed weekly
- [ ] Sensitive data encrypted
- [ ] Prepared statements used everywhere
- [ ] Input validation implemented
- [ ] Backup encryption enabled
- [ ] Access control tested
- [ ] Security patches applied regularly

---

## Incident Response

In case of security breach:

1. **Immediate**: Disconnect affected systems
2. **Investigation**: Review audit logs
3. **Notification**: Alert stakeholders
4. **Recovery**: Restore from secure backup
5. **Prevention**: Implement fixes
6. **Documentation**: Record incident details

