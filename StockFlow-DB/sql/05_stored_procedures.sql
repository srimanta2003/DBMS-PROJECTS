-- ============================================================================
-- StockFlow DB - Stored Procedures for Business Logic
-- Version: 1.0.0
-- Purpose: Automated business workflows and operations
-- ============================================================================

USE stockflow_db;

DELIMITER $$

-- ============================================================================
-- INVENTORY MANAGEMENT PROCEDURES
-- ============================================================================

-- 1. Create Purchase Order
DROP PROCEDURE IF EXISTS sp_create_purchase_order$$
CREATE PROCEDURE sp_create_purchase_order(
    IN p_supplier_id INT,
    IN p_warehouse_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    IN p_expected_delivery DATE,
    OUT p_order_id INT,
    OUT p_status VARCHAR(100)
)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_order_number VARCHAR(50);
    DECLARE v_unit_price DECIMAL(10,2);
    DECLARE v_total_amount DECIMAL(12,2);
    
    START TRANSACTION;
    
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;
            SET p_status = 'ERROR: Transaction rolled back';
            SET p_order_id = NULL;
        END;
        
        -- Validate supplier
        IF NOT EXISTS (SELECT 1 FROM suppliers WHERE supplier_id = p_supplier_id AND is_active = TRUE) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid or inactive supplier';
        END IF;
        
        -- Validate product
        IF NOT EXISTS (SELECT 1 FROM products WHERE product_id = p_product_id AND is_active = TRUE) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid or inactive product';
        END IF;
        
        -- Validate warehouse
        IF NOT EXISTS (SELECT 1 FROM warehouses WHERE warehouse_id = p_warehouse_id AND is_active = TRUE) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid or inactive warehouse';
        END IF;
        
        -- Get product cost price
        SELECT cost_price INTO v_unit_price FROM products WHERE product_id = p_product_id;
        
        -- Calculate total amount
        SET v_total_amount = p_quantity * v_unit_price;
        
        -- Generate order number
        SET v_order_number = CONCAT('PO-', DATE_FORMAT(NOW(), '%Y%m%d'), '-', LPAD(LAST_INSERT_ID() + 1, 6, '0'));
        
        -- Create order
        INSERT INTO orders (
            order_type, order_number, supplier_id, warehouse_id, order_date, 
            required_date, order_status, order_total, created_by
        ) VALUES (
            'PURCHASE', v_order_number, p_supplier_id, p_warehouse_id, CURDATE(),
            p_expected_delivery, 'CONFIRMED', v_total_amount, 1
        );
        
        SET p_order_id = LAST_INSERT_ID();
        
        -- Add order item
        INSERT INTO order_items (
            order_id, product_id, quantity_ordered, unit_price, item_status
        ) VALUES (
            p_order_id, p_product_id, p_quantity, v_unit_price, 'CONFIRMED'
        );
        
        -- Create notification
        INSERT INTO notifications (
            user_id, notification_type, title, message, priority
        ) VALUES (
            1, 'PURCHASE_ORDER', 'New Purchase Order Created',
            CONCAT('PO ', v_order_number, ' created for ', p_quantity, ' units'),
            'MEDIUM'
        );
        
        COMMIT;
        SET p_status = 'SUCCESS: Purchase order created';
    END;
END$$

-- 2. Record Stock Movement
DROP PROCEDURE IF EXISTS sp_record_stock_movement$$
CREATE PROCEDURE sp_record_stock_movement(
    IN p_product_id INT,
    IN p_from_location_id INT,
    IN p_to_location_id INT,
    IN p_quantity INT,
    IN p_reason VARCHAR(200),
    IN p_employee_id INT,
    OUT p_movement_id INT,
    OUT p_status VARCHAR(100)
)
DETERMINISTIC
MODIFIES SQL DATA
BEGIN
    DECLARE v_from_quantity INT;
    DECLARE v_available_qty INT;
    DECLARE v_movement_type ENUM('RECEIPT', 'SHIPMENT', 'TRANSFER', 'ADJUSTMENT', 'WRITE_OFF', 'RETURN', 'DAMAGE');
    
    START TRANSACTION;
    
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;
            SET p_status = 'ERROR: Transaction rolled back';
            SET p_movement_id = NULL;
        END;
        
        -- Determine movement type
        IF p_from_location_id IS NULL THEN
            SET v_movement_type = 'RECEIPT';
        ELSEIF p_to_location_id IS NULL THEN
            SET v_movement_type = 'SHIPMENT';
        ELSE
            SET v_movement_type = 'TRANSFER';
        END IF;
        
        -- Validate available quantity if moving from location
        IF p_from_location_id IS NOT NULL THEN
            SELECT (quantity_on_hand - quantity_reserved) INTO v_available_qty
            FROM inventory
            WHERE product_id = p_product_id AND location_id = p_from_location_id;
            
            IF v_available_qty < p_quantity THEN
                SIGNAL SQLSTATE '45000' 
                SET MESSAGE_TEXT = 'Insufficient inventory available for movement';
            END IF;
            
            -- Deduct from source location
            UPDATE inventory
            SET quantity_on_hand = quantity_on_hand - p_quantity
            WHERE product_id = p_product_id AND location_id = p_from_location_id;
        END IF;
        
        -- Add to destination location if applicable
        IF p_to_location_id IS NOT NULL THEN
            UPDATE inventory
            SET quantity_on_hand = quantity_on_hand + p_quantity
            WHERE product_id = p_product_id AND location_id = p_to_location_id;
            
            -- If inventory doesn't exist, create it
            IF ROW_COUNT() = 0 THEN
                INSERT INTO inventory (
                    product_id, location_id, warehouse_id, quantity_on_hand, quantity_reserved
                ) SELECT 
                    p_product_id, p_to_location_id, w.warehouse_id, p_quantity, 0
                FROM locations l
                JOIN warehouses w ON l.warehouse_id = w.warehouse_id
                WHERE l.location_id = p_to_location_id;
            END IF;
        END IF;
        
        -- Record movement
        INSERT INTO stock_movements (
            product_id, from_location_id, to_location_id, movement_type,
            quantity_moved, movement_date, movement_time, reason, employee_id
        ) VALUES (
            p_product_id, p_from_location_id, p_to_location_id, v_movement_type,
            p_quantity, CURDATE(), CURTIME(), p_reason, p_employee_id
        );
        
        SET p_movement_id = LAST_INSERT_ID();
        
        COMMIT;
        SET p_status = 'SUCCESS: Stock movement recorded';
    END;
END$$

-- 3. Update Inventory Reorder Status
DROP PROCEDURE IF EXISTS sp_update_reorder_status$$
CREATE PROCEDURE sp_update_reorder_status()
DETERMINISTIC
MODIFIES SQL DATA
BEGIN
    UPDATE inventory i
    JOIN products p ON i.product_id = p.product_id
    SET i.reorder_status = CASE 
        WHEN i.quantity_on_hand = 0 THEN 'CRITICAL'
        WHEN i.quantity_on_hand <= p.reorder_level THEN 'CRITICAL'
        WHEN i.quantity_on_hand <= (p.reorder_level * 1.5) THEN 'LOW'
        WHEN i.quantity_on_hand > (p.reorder_quantity * 3) THEN 'EXCESS'
        ELSE 'OK'
    END;
END$$

-- ============================================================================
-- ORDER MANAGEMENT PROCEDURES
-- ============================================================================

-- 4. Complete Order
DROP PROCEDURE IF EXISTS sp_complete_order$$
CREATE PROCEDURE sp_complete_order(
    IN p_order_id INT,
    IN p_employee_id INT,
    OUT p_status VARCHAR(100)
)
DETERMINISTIC
MODIFIES SQL DATA
BEGIN
    DECLARE v_order_type VARCHAR(20);
    DECLARE v_order_total DECIMAL(12,2);
    DECLARE v_total_received DECIMAL(12,2);
    
    START TRANSACTION;
    
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;
            SET p_status = 'ERROR: Transaction rolled back';
        END;
        
        -- Get order details
        SELECT order_type, order_total INTO v_order_type, v_order_total
        FROM orders WHERE order_id = p_order_id;
        
        IF v_order_type IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order not found';
        END IF;
        
        -- Calculate total received
        SELECT SUM(quantity_received * unit_price) INTO v_total_received
        FROM order_items WHERE order_id = p_order_id;
        
        -- Update order status
        UPDATE orders
        SET order_status = 'DELIVERED'
        WHERE order_id = p_order_id;
        
        -- Log the action
        INSERT INTO audit_logs (
            user_id, action_type, table_name, record_id, timestamp, status
        ) VALUES (
            p_employee_id, 'UPDATE', 'orders', p_order_id, NOW(), 'SUCCESS'
        );
        
        COMMIT;
        SET p_status = 'SUCCESS: Order completed';
    END;
END$$

-- 5. Generate Inventory Report
DROP PROCEDURE IF EXISTS sp_generate_inventory_report$$
CREATE PROCEDURE sp_generate_inventory_report(
    IN p_start_date DATE,
    IN p_end_date DATE
)
READS SQL DATA
BEGIN
    SELECT 
        w.warehouse_name,
        p.product_name,
        p.sku,
        c.category_name,
        SUM(i.quantity_on_hand) AS total_on_hand,
        SUM(i.quantity_reserved) AS total_reserved,
        SUM(i.quantity_on_hand * p.standard_price) AS inventory_value,
        ROUND(AVG(DATEDIFF(p_end_date, i.last_counted_date)), 0) AS days_since_count,
        CASE 
            WHEN SUM(i.quantity_on_hand) <= p.reorder_level THEN 'ACTION_REQUIRED'
            ELSE 'OK'
        END AS status
    FROM inventory i
    JOIN products p ON i.product_id = p.product_id
    JOIN categories c ON p.category_id = c.category_id
    JOIN warehouses w ON i.warehouse_id = w.warehouse_id
    WHERE i.updated_at BETWEEN p_start_date AND p_end_date
    GROUP BY w.warehouse_name, p.product_name, p.sku, c.category_name
    ORDER BY w.warehouse_name, inventory_value DESC;
END$$

-- ============================================================================
-- SUPPLIER MANAGEMENT PROCEDURES
-- ============================================================================

-- 6. Update Supplier Rating
DROP PROCEDURE IF EXISTS sp_update_supplier_rating$$
CREATE PROCEDURE sp_update_supplier_rating(
    IN p_supplier_id INT,
    IN p_quality_rating DECIMAL(3,2),
    IN p_on_time_pct DECIMAL(5,2)
)
DETERMINISTIC
MODIFIES SQL DATA
BEGIN
    DECLARE v_overall_rating DECIMAL(3,2);
    
    SET v_overall_rating = (p_quality_rating + p_on_time_pct / 100) / 2;
    
    UPDATE suppliers
    SET 
        quality_rating = p_quality_rating,
        on_time_delivery_pct = p_on_time_pct,
        rating = v_overall_rating,
        updated_at = NOW()
    WHERE supplier_id = p_supplier_id;
END$$

-- ============================================================================
-- REPORTING PROCEDURES
-- ============================================================================

-- 7. Get Monthly Sales Summary
DROP PROCEDURE IF EXISTS sp_get_monthly_sales_summary$$
CREATE PROCEDURE sp_get_monthly_sales_summary(
    IN p_year INT,
    IN p_month INT
)
READS SQL DATA
BEGIN
    SELECT 
        DATE(o.order_date) AS sale_date,
        o.order_number,
        CONCAT(o.customer_name, '') AS customer,
        COUNT(oi.order_item_id) AS item_count,
        SUM(oi.quantity_ordered) AS total_qty,
        SUM(oi.line_total) AS total_amount,
        o.order_status
    FROM orders o
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    WHERE YEAR(o.order_date) = p_year 
    AND MONTH(o.order_date) = p_month
    AND o.order_type = 'SALES'
    GROUP BY DATE(o.order_date), o.order_number, o.customer_name, o.order_status
    ORDER BY DATE(o.order_date) DESC;
END$$

-- 8. Get Low Stock Alert List
DROP PROCEDURE IF EXISTS sp_get_low_stock_items$$
CREATE PROCEDURE sp_get_low_stock_items()
READS SQL DATA
BEGIN
    SELECT * FROM v_low_stock_alert
    LIMIT 100;
END$$

-- ============================================================================
-- DATA MAINTENANCE PROCEDURES
-- ============================================================================

-- 9. Archive Old Records
DROP PROCEDURE IF EXISTS sp_archive_old_records$$
CREATE PROCEDURE sp_archive_old_records(
    IN p_archive_months INT
)
DETERMINISTIC
MODIFIES SQL DATA
BEGIN
    DECLARE v_cutoff_date DATE;
    SET v_cutoff_date = DATE_SUB(CURDATE(), INTERVAL p_archive_months MONTH);
    
    DELETE FROM stock_movements 
    WHERE movement_date < v_cutoff_date
    AND movement_type IN ('ADJUSTMENT', 'WRITE_OFF');
    
    DELETE FROM audit_logs 
    WHERE timestamp < v_cutoff_date;
    
    DELETE FROM notifications 
    WHERE created_at < v_cutoff_date
    AND is_read = TRUE;
END$$

-- 10. Recalculate Inventory Values
DROP PROCEDURE IF EXISTS sp_recalculate_inventory_values$$
CREATE PROCEDURE sp_recalculate_inventory_values()
DETERMINISTIC
MODIFIES SQL DATA
BEGIN
    -- Update reorder status for all items
    CALL sp_update_reorder_status();
    
    -- Log the action
    INSERT INTO audit_logs (
        user_id, action_type, table_name, timestamp, status
    ) VALUES (
        1, 'EXECUTE', 'inventory', NOW(), 'SUCCESS'
    );
END$$

-- 11. Generate Supplier Performance Report
DROP PROCEDURE IF EXISTS sp_get_supplier_performance$$
CREATE PROCEDURE sp_get_supplier_performance()
READS SQL DATA
BEGIN
    SELECT * FROM v_supplier_performance
    ORDER BY overall_performance_score DESC;
END$$

-- 12. Generate Warehouse Utilization Report
DROP PROCEDURE IF EXISTS sp_get_warehouse_utilization$$
CREATE PROCEDURE sp_get_warehouse_utilization()
READS SQL DATA
BEGIN
    SELECT * FROM v_warehouse_utilization
    ORDER BY utilization_percentage DESC;
END$$

DELIMITER ;

-- ============================================================================
-- VERIFY PROCEDURES
-- ============================================================================

SELECT 'All stored procedures created successfully!' AS status;

COMMIT;
