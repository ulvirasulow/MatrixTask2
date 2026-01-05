CREATE TABLE stg_raw_export (
    order_id VARCHAR(50),
    order_ts TIMESTAMP,
    order_date DATE,
    sales_channel VARCHAR(50),
    payment_method VARCHAR(50),
    device_type VARCHAR(50),
    customer_id VARCHAR(50),
    customer_name VARCHAR(100),
    customer_city VARCHAR(50),
    customer_country VARCHAR(50),
    segment VARCHAR(50),
    delivery_instructions VARCHAR(255),
    shipment_id VARCHAR(50),
    carrier VARCHAR(50),
    shipped_ts TIMESTAMP,
    delivered_ts TIMESTAMP,
    line_nbr INT,
    product_id VARCHAR(50),
    sku VARCHAR(50),
    category_code VARCHAR(50),
    brand VARCHAR(50),
    quantity INT,
    unit_price DECIMAL(10, 2),
    discount_rate DECIMAL(10, 2),
    line_net_amount DECIMAL(10, 2),
    line_vat_amount DECIMAL(10, 2),
    shipping_fee DECIMAL(10, 2),
    order_discount DECIMAL(10, 2),
    grand_total DECIMAL(10, 2),
    is_gift CHAR(1),
    gift_wrap CHAR(1),
    requires_id_check CHAR(1),
    promo_stackable CHAR(1),
    promos_applied_text TEXT,
    issues_text TEXT,
    backorder_flag CHAR(1)
);


CREATE TABLE dim_customer (
    customer_key SERIAL PRIMARY KEY,
    customer_id VARCHAR(50) UNIQUE,
    full_name VARCHAR(100),
    city VARCHAR(50),
    country VARCHAR(50),
    segment VARCHAR(50)
);

CREATE TABLE dim_product (
    product_key SERIAL PRIMARY KEY,
    product_id VARCHAR(50) UNIQUE,
    sku VARCHAR(50),
    brand VARCHAR(50),
    category_code VARCHAR(50)
);

CREATE TABLE dim_shipping (
    shipping_key SERIAL PRIMARY KEY,
    shipment_id VARCHAR(50),
    carrier VARCHAR(50),
    delivery_instructions VARCHAR(255)
);

CREATE TABLE dim_order_attributes (
    attribute_key SERIAL PRIMARY KEY,
    sales_channel VARCHAR(50),
    payment_method VARCHAR(50),
    device_type VARCHAR(50),
    is_gift CHAR(1),
    CONSTRAINT uk_order_attributes UNIQUE (sales_channel, payment_method, device_type, is_gift)
);

CREATE TABLE fact_sales (
    sales_key SERIAL PRIMARY KEY,
    order_id VARCHAR(50),
    line_nbr INT,
    order_date DATE,
    customer_key INT REFERENCES dim_customer(customer_key),
    product_key INT REFERENCES dim_product(product_key),
    shipping_key INT REFERENCES dim_shipping(shipping_key),
    attribute_key INT REFERENCES dim_order_attributes(attribute_key),
    order_ts TIMESTAMP,
    quantity INT,
    unit_price DECIMAL(10,2),
    line_net_amount DECIMAL(10,2),
    line_vat_amount DECIMAL(10,2),
    discount_rate DECIMAL(10,2)
);

INSERT INTO dim_customer (customer_id, full_name, city, country, segment)
SELECT DISTINCT customer_id, customer_name, customer_city, customer_country, segment
FROM stg_raw_export;

INSERT INTO dim_product (product_id, sku, brand, category_code)
SELECT DISTINCT product_id, sku, brand, category_code
FROM stg_raw_export;

INSERT INTO dim_shipping (shipment_id, carrier, delivery_instructions)
SELECT DISTINCT shipment_id, carrier, delivery_instructions
FROM stg_raw_export
WHERE shipment_id IS NOT NULL;

INSERT INTO dim_order_attributes (sales_channel, payment_method, device_type, is_gift)
SELECT DISTINCT sales_channel, payment_method, device_type, is_gift
FROM stg_raw_export;

INSERT INTO fact_sales (
    order_id, line_nbr, order_date,
    customer_key, product_key, shipping_key, attribute_key,
    order_ts, quantity, unit_price, line_net_amount, line_vat_amount, discount_rate
)
SELECT
    s.order_id, s.line_nbr, s.order_date, c.customer_key,
    p.product_key, sh.shipping_key, a.attribute_key,
    s.order_ts, s.quantity, s.unit_price,
    s.line_net_amount, s.line_vat_amount, s.discount_rate
FROM stg_raw_export s
LEFT JOIN dim_customer c ON s.customer_id = c.customer_id
LEFT JOIN dim_product p ON s.product_id = p.product_id
LEFT JOIN dim_shipping sh ON s.shipment_id = sh.shipment_id
LEFT JOIN dim_order_attributes a ON
    s.sales_channel = a.sales_channel AND
    s.payment_method = a.payment_method AND
    s.device_type = a.device_type AND
    s.is_gift = a.is_gift;
