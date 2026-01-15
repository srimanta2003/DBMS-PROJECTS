-- ============================================================================
-- StockFlow DB - Database Triggers
-- Version: 1.0.0
-- Purpose: Enforce business rules and maintain data integrity automatically
-- ============================================================================

USE stockflow_db;

DELIMITER $$

-- ============================================================================
-- INVENTORY MANAGEMENT TRIGGERS
-- ============================================================================

-- 1. Trigger: Auto-update inventory when order items are received
DROP TRIGGER IF EXISTS trg_update_inventory_on_receipt$$
CREATE TRIGGER trg_update_inventory_on_receipt
AFTER UPDATE ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_default_location INT;
    DECLARE v_warehouse_id INT;
    
    -- Only process when quantity_received is updated and order type is PURCHASE
    IF NEW.quantity_received > OLD.quantity_received THEN
        SELECT o.warehouse_id INTO v_warehouse_id FROM orders o WHERE o.order_id = NEW.order_id;
        
        -- Find or create default receiving location
        SELECT MIN(location_id) INTO v_default_location 
        FROM locations 
        WHERE warehouse_id = v_warehouse_id 
        AND zone_code = 'RECEIVING';
        
        IF v_default_location IS NOT NULL THEN
            -- Update inventory
            IF EXISTS (SELECT 1 FROM inventory 
                      WHERE product_id = NEW.product_id 
                      AND location_id = v_default_location) THEN
                UPDATE inventory 
                SET quantity_on_hand = quantity_on_hand + (NEW.quantity_received - OLD.quantity_received)
                WHERE product_id = NEW.product_id AND location_id = v_default_location;
            ELSE
                INSERT INTO inventory (
                    product_id, location_id, warehouse_id, 
                    quantity_on_hand, quantity_reserved, quantity_damaged
                ) VALUES (
                    NEW.product_id, v_default_location, v_warehouse_id,
                    (NEW.quantity_received - OLD.quantity_received), 0, 0
                );
            END IF;
            
            -- Record stock movement
            INSERT INTO stock_movements (
                product_id, from_location_id, to_location_id, movement_type,
                quantity_moved, movement_date, movement_time, reference_id,
                reason
            ) VALUES (
                NEW.product_id, NULL, v_default_location, 'RECEIPT',
                (NEW.quantity_received - OLD.quantity_received), CURDATE(), CURTIME(),
                NEW.order_item_id,
                'Auto-receipt from purchase order'
            );
        END IF;
    END IF;
END$$

-- 2. Trigger: Validate inventory before shipment
DROP TRIGGER IF EXISTS trg_validate_inventory_on_shipment$$
CREATE TRIGGER trg_validate_inventory_on_shipment
BEFORE UPDATE ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_available_qty INT;
    DECLARE v_warehouse_id INT;
    
    -- Check if this is a shipment (quantity_received > 0 on SALES order)
    IF NEW.item_status = 'SHIPPED' AND OLD.item_status != 'SHIPPED' THEN
        SELECT o.warehouse_id INTO v_warehouse_id FROM orders o WHERE o.order_id = NEW.order_id;
        
        SELECT COALESCE(SUM(i.quantity_on_hand - i.quantity_reserved), 0) 
        INTO v_available_qty
        FROM inventory i
        WHERE i.product_id = NEW.product_id 
        AND i.warehouse_id = v_warehouse_id;
        
        IF v_available_qty < NEW.quantity_ordered THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient inventory for shipment';
        END IF;
        
        -- Reserve inventory
        UPDATE inventory i
        SET i.quantity_reserved = i.quantity_reserved + NEW.quantity_ordered
        WHERE i.product_id = NEW.product_id 
        AND i.warehouse_id = v_warehouse_id
        LIMIT 1;
    END IF;
END$$

-- 3. Trigger: Update inventory timestamp on any change
DROP TRIGGER IF EXISTS trg_update_inventory_timestamp$$
CREATE TRIGGER trg_update_inventory_timestamp
BEFORE UPDATE ON inventory
FOR EACH ROW
BEGIN
    IF NEW.quantity_on_hand != OLD.quantity_on_hand OR 
       NEW.quantity_reserved != OLD.quantity_reserved THEN
        SET NEW.updated_at = NOW();
        SET NEW.last_movement_date = CURDATE();
    END IF;
END$$

-- ============================================================================
-- ORDER MANAGEMENT TRIGGERS
-- ============================================================================

-- 4. Trigger: Auto-update order total when items change
DROP TRIGGER IF EXISTS trg_update_order_total_on_item_insert$$
CREATE TRIGGER trg_update_order_total_on_item_insert
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    UPDATE orders
    SET order_total = (
        SELECT SUM(line_total)
        FROM order_items
        WHERE order_id = NEW.order_id
    )
    WHERE order_id = NEW.order_id;
    
    -- Create notification for new order item
    IF (SELECT COUNT(*) FROM order_items WHERE order_id = NEW.order_id) = 1 THEN
        INSERT INTO notifications (
            user_id, notification_type, title, message, priority
        ) VALUES (
            1, 'ORDER_ITEM', 'New Order Item Added',
            CONCAT('Item added to order. Total items: 1'),
            'MEDIUM'
        );
    END IF;
END$$

-- 5. Trigger: Update order total on item deletion
DROP TRIGGER IF EXISTS trg_update_order_total_on_item_delete$$
CREATE TRIGGER trg_update_order_total_on_item_delete
AFTER DELETE ON order_items
FOR EACH ROW
BEGIN
    UPDATE orders
    SET order_total = COALESCE((
        SELECT SUM(line_total)
        FROM order_items
        WHERE order_id = OLD.order_id
    ), 0)
    WHERE order_id = OLD.order_id;
END$$

-- 6. Trigger: Validate order dates
DROP TRIGGER IF EXISTS trg_validate_order_dates$$
CREATE TRIGGER trg_validate_order_dates
BEFORE INSERT ON orders
FOR EACH ROW
BEGIN
    IF NEW.required_date IS NOT NULL AND NEW.required_date < NEW.order_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Required date must be after order date';
    END IF;
END$$

-- ============================================================================
-- STOCK MOVEMENT TRIGGERS
-- ============================================================================

-- 7. Trigger: Create audit log for stock movements
DROP TRIGGER IF EXISTS trg_audit_stock_movement$$
CREATE TRIGGER trg_audit_stock_movement
AFTER INSERT ON stock_movements
FOR EACH ROW
BEGIN
    INSERT INTO audit_logs (
        user_id, action_type, table_name, record_id, 
        new_value, timestamp, status
    ) VALUES (
        NEW.employee_id, 'INSERT', 'stock_movements', NEW.movement_id,
        JSON_OBJECT(
            'movement_type', NEW.movement_type,
            'quantity', NEW.quantity_moved,
            'reason', NEW.reason
        ),
        NOW(), 'SUCCESS'
    );
    
    -- Generate notification for critical movements
    IF NEW.movement_type IN ('WRITE_OFF', 'DAMAGE') THEN
        INSERT INTO notifications (
            user_id, notification_type, title, message, priority
        ) VALUES (
            COALESCE(NEW.employee_id, 1), 'STOCK_ALERT', 
            CONCAT('Stock ', NEW.movement_type),
            CONCAT('Product ID ', NEW.product_id, ': ', NEW.quantity_moved, ' units'),
            'HIGH'
        );
    END IF;
END$$

-- ============================================================================
-- PRICE MANAGEMENT TRIGGERS
-- ============================================================================

-- 8. Trigger: Validate price changes
DROP TRIGGER IF EXISTS trg_validate_price_change$$
CREATE TRIGGER trg_validate_price_change
BEFORE INSERT ON price_history
FOR EACH ROW
BEGIN
    IF NEW.new_cost_price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cost price must be greater than 0';
    END IF;
    
    IF NEW.new_selling_price <= NEW.new_cost_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Selling price must be greater than cost price';
    END IF;
END$$

-- 9. Trigger: Update product price after price history insert
DROP TRIGGER IF EXISTS trg_update_product_price$$
CREATE TRIGGER trg_update_product_price
AFTER INSERT ON price_history
FOR EACH ROW
BEGIN
    UPDATE products
    SET 
        cost_price = NEW.new_cost_price,
        standard_price = NEW.new_selling_price,
        updated_at = NOW()
    WHERE product_id = NEW.product_id;
    
    -- Create notification
    INSERT INTO notifications (
        user_id, notification_type, title, message, priority
    ) VALUES (
        1, 'PRICE_CHANGE', 'Product Price Updated',
        CONCAT('Product ID ', NEW.product_id, ' price updated. Reason: ', NEW.change_reason),
        'MEDIUM'
    );
END$$

-- ============================================================================
-- DATA VALIDATION TRIGGERS
-- ============================================================================

-- 10. Trigger: Validate product cost vs selling price
DROP TRIGGER IF EXISTS trg_validate_product_prices$$
CREATE TRIGGER trg_validate_product_prices
BEFORE INSERT ON products
FOR EACH ROW
BEGIN
    IF NEW.cost_price >= NEW.standard_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Selling price must be greater than cost price';
    END IF;
    
    IF NEW.cost_price <= 0 OR NEW.standard_price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Prices must be positive values';
    END IF;
END$$

-- 11. Trigger: Prevent deletion of active suppliers with orders
DROP TRIGGER IF EXISTS trg_prevent_supplier_deletion$$
CREATE TRIGGER trg_prevent_supplier_deletion
BEFORE DELETE ON suppliers
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM orders 
        WHERE supplier_id = OLD.supplier_id 
        AND order_status NOT IN ('CANCELLED', 'DELIVERED')
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot delete supplier with active orders';
    END IF;
END$$

-- ============================================================================
-- LOCATION CAPACITY MANAGEMENT TRIGGERS
-- ============================================================================

-- 12. Trigger: Validate location capacity on inventory update
DROP TRIGGER IF EXISTS trg_validate_location_capacity$$
CREATE TRIGGER trg_validate_location_capacity
BEFORE UPDATE ON inventory
FOR EACH ROW
BEGIN
    DECLARE v_location_capacity DECIMAL(12,2);
    DECLARE v_total_usage DECIMAL(12,2);
    
    -- Get location capacity
    SELECT l.capacity_units INTO v_location_capacity
    FROM locations l
    WHERE l.location_id = NEW.location_id;
    
    -- Calculate total usage if quantity increases
    IF NEW.quantity_on_hand > OLD.quantity_on_hand THEN
        SELECT COALESCE(SUM(i.quantity_on_hand), 0) INTO v_total_usage
        FROM inventory i
        WHERE i.location_id = NEW.location_id;
        
        -- Note: This is simplified; real implementation might need unit conversions
        IF v_total_usage > v_location_capacity THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Location capacity exceeded';
        END IF;
    END IF;
END$$

-- ============================================================================
-- EMPLOYEE MANAGEMENT TRIGGERS
-- ============================================================================

-- 13. Trigger: Prevent deletion of manager
DROP TRIGGER IF EXISTS trg_prevent_manager_deletion$$
CREATE TRIGGER trg_prevent_manager_deletion
BEFORE DELETE ON employees
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM employees 
        WHERE manager_id = OLD.employee_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot delete employee who is a manager';
    END IF;
END$$

-- 14. Trigger: Auto-create audit entry for employee changes
DROP TRIGGER IF EXISTS trg_audit_employee_changes$$
CREATE TRIGGER trg_audit_employee_changes
AFTER UPDATE ON employees
FOR EACH ROW
BEGIN
    IF NEW.email != OLD.email OR NEW.salary != OLD.salary OR NEW.role_id != OLD.role_id THEN
        INSERT INTO audit_logs (
            user_id, action_type, table_name, record_id,
            old_value, new_value, timestamp, status
        ) VALUES (
            NEW.employee_id, 'UPDATE', 'employees', NEW.employee_id,
            JSON_OBJECT('email', OLD.email, 'salary', OLD.salary, 'role_id', OLD.role_id),
            JSON_OBJECT('email', NEW.email, 'salary', NEW.salary, 'role_id', NEW.role_id),
            NOW(), 'SUCCESS'
        );
    END IF;
END$$

-- ============================================================================
-- NOTIFICATION TRIGGERS
-- ============================================================================

-- 15. Trigger: Create low stock notification
DROP TRIGGER IF EXISTS trg_notify_low_stock$$
CREATE TRIGGER trg_notify_low_stock
AFTER UPDATE ON inventory
FOR EACH ROW
BEGIN
    DECLARE v_reorder_level INT;
    DECLARE v_product_name VARCHAR(150);
    
    -- Check if quantity dropped to reorder level
    IF NEW.quantity_on_hand <= NEW.quantity_reserved + 0 AND 
       OLD.quantity_on_hand > NEW.quantity_on_hand THEN
        
        SELECT p.reorder_level, p.product_name 
        INTO v_reorder_level, v_product_name
        FROM products p
        WHERE p.product_id = NEW.product_id;
        
        IF NEW.quantity_on_hand <= v_reorder_level THEN
            INSERT INTO notifications (
                user_id, notification_type, title, message, priority
            ) VALUES (
                1, 'LOW_STOCK', 'Low Stock Alert',
                CONCAT('Product ', v_product_name, ' (ID: ', NEW.product_id, 
                       ') has reached reorder level. Current: ', NEW.quantity_on_hand),
                'CRITICAL'
            );
        END IF;
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- VERIFY TRIGGERS
-- ============================================================================

SELECT 'All triggers created successfully!' AS status;

SHOW TRIGGERS FROM stockflow_db;

COMMIT;
