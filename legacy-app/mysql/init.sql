CREATE TABLE IF NOT EXISTS orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_ref VARCHAR(32) NOT NULL UNIQUE,
    customer_name VARCHAR(100) NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    status VARCHAR(24) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT IGNORE INTO orders (order_ref, customer_name, amount, status) VALUES
    ('ORD-1001', 'Acme Logistics', 1245.50, 'SETTLED'),
    ('ORD-1002', 'Northwind Freight', 890.00, 'PENDING'),
    ('ORD-1003', 'Summit Payments', 4320.75, 'SETTLED'),
    ('ORD-1004', 'BlueRidge Energy', 615.20, 'PROCESSING'),
    ('ORD-1005', 'Harbor Retail', 2100.00, 'SETTLED');
