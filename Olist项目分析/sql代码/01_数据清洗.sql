--#数据清洗
-- ============================================================
-- 第1张表验证：olist_orders_dataset
PRAGMA table_info(olist_orders_dataset);
SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT order_id) AS 唯一订单数,
    COUNT(*) - COUNT(DISTINCT order_id) AS 重复订单数,
    SUM(CASE WHEN order_id IS NULL OR order_id = '' THEN 1 ELSE 0 END) AS order_id为空,
    SUM(CASE WHEN customer_id IS NULL OR customer_id = '' THEN 1 ELSE 0 END) AS customer_id为空,
    SUM(CASE WHEN order_status IS NULL OR order_status = '' THEN 1 ELSE 0 END) AS order_status为空,
    SUM(CASE WHEN order_purchase_timestamp IS NULL OR order_purchase_timestamp = '' THEN 1 ELSE 0 END) AS 购买时间为空,
    SUM(CASE WHEN order_delivered_customer_date IS NULL OR order_delivered_customer_date = '' THEN 1 ELSE 0 END) AS 送达时间为空,
    SUM(CASE WHEN order_estimated_delivery_date IS NULL OR order_estimated_delivery_date = '' THEN 1 ELSE 0 END) AS 预估时间为空,
    SUM(CASE 
        WHEN order_delivered_customer_date < order_purchase_timestamp 
        THEN 1 ELSE 0 
    END) AS 送达早于购买,

    SUM(CASE 
        WHEN order_estimated_delivery_date < order_purchase_timestamp 
        THEN 1 ELSE 0 
    END) AS 预估早于购买,

    SUM(CASE 
        WHEN order_delivered_customer_date < order_delivered_carrier_date 
        THEN 1 ELSE 0 
    END) AS 送达早于发货,

    SUM(CASE 
        WHEN order_status NOT IN ('delivered', 'shipped', 'processing', 'canceled', 'unavailable', 'invoiced', 'created', 'approved') 
        THEN 1 ELSE 0 
    END) AS 非法状态,

    SUM(CASE 
        WHEN order_id LIKE '%[^ -~]%' OR order_id = ' ' 
        THEN 1 ELSE 0 
    END) AS order_id乱码,

    SUM(CASE 
        WHEN customer_id LIKE '%[^ -~]%' OR customer_id = ' ' 
        THEN 1 ELSE 0 
    END) AS customer_id乱码

FROM olist_orders_dataset;
-- ============================================================
-- 第1张表清洗：olist_orders_dataset
-- ============================================================

CREATE TABLE olist_orders_clean AS
SELECT 
    order_id,
    customer_id,
    order_status,
    datetime(order_purchase_timestamp) AS order_purchase_timestamp,
    datetime(order_approved_at) AS order_approved_at,
    datetime(order_delivered_carrier_date) AS order_delivered_carrier_date,
    datetime(order_delivered_customer_date) AS order_delivered_customer_date,
    datetime(order_estimated_delivery_date) AS order_estimated_delivery_date
FROM olist_orders_dataset
WHERE 
    -- 删除数据：送达时间早于购买时间
    (order_delivered_customer_date IS NULL 
     OR datetime(order_delivered_customer_date) >= datetime(order_purchase_timestamp))
    
    -- 删除数据：送达时间早于发货时间
    AND (order_delivered_customer_date IS NULL 
         OR order_delivered_carrier_date IS NULL
         OR datetime(order_delivered_customer_date) >= datetime(order_delivered_carrier_date))
    
    -- 删除数据：预估时间早于购买时间
    AND (order_estimated_delivery_date IS NULL 
         OR datetime(order_estimated_delivery_date) >= datetime(order_purchase_timestamp))
    
    -- 删除非法状态
    AND order_status IN ('delivered', 'shipped', 'processing', 'canceled', 
                         'unavailable', 'invoiced', 'created', 'approved');
    
第2张表验证：olist_customers_dataset
-- ============================================================
PRAGMA table_info(olist_customers_dataset);

SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT customer_id) AS 唯一客户数,
    COUNT(*) - COUNT(DISTINCT customer_id) AS 重复客户数,

    SUM(CASE WHEN customer_id IS NULL OR customer_id = '' THEN 1 ELSE 0 END) AS customer_id为空,
    SUM(CASE WHEN customer_unique_id IS NULL OR customer_unique_id = '' THEN 1 ELSE 0 END) AS customer_unique_id为空,
    SUM(CASE WHEN customer_zip_code_prefix IS NULL OR customer_zip_code_prefix = '' THEN 1 ELSE 0 END) AS 邮编为空,
    SUM(CASE WHEN customer_city IS NULL OR customer_city = '' THEN 1 ELSE 0 END) AS 城市为空,
    SUM(CASE WHEN customer_state IS NULL OR customer_state = '' THEN 1 ELSE 0 END) AS 州为空,

    SUM(CASE 
        WHEN customer_id LIKE '%[^ -~]%' OR customer_id = ' ' 
        THEN 1 ELSE 0 
    END) AS customer_id乱码

FROM olist_customers_dataset;
--====olist_customers_dataset无需清洗
-- ====================================================

CREATE TABLE olist_customers_clean AS
SELECT 
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM olist_customers_dataset;
-- ============================================================
-- 第3张表验证：olist_order_items_dataset
-- ============================================================
PRAGMA table_info(olist_order_items_dataset);

SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT order_id || '-' || order_item_id) AS 唯一组合数,
    COUNT(*) - COUNT(DISTINCT order_id || '-' || order_item_id) AS 重复数,

    SUM(CASE WHEN order_id IS NULL OR order_id = '' THEN 1 ELSE 0 END) AS order_id为空,
    SUM(CASE WHEN order_item_id IS NULL THEN 1 ELSE 0 END) AS order_item_id为空,
    SUM(CASE WHEN product_id IS NULL OR product_id = '' THEN 1 ELSE 0 END) AS product_id为空,
    SUM(CASE WHEN seller_id IS NULL OR seller_id = '' THEN 1 ELSE 0 END) AS seller_id为空,
    SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS price为空,
    SUM(CASE WHEN freight_value IS NULL THEN 1 ELSE 0 END) AS freight_value为空,

    SUM(CASE WHEN price <= 0 THEN 1 ELSE 0 END) AS price小于等于0,
    SUM(CASE WHEN freight_value < 0 THEN 1 ELSE 0 END) AS freight_value负数,

    SUM(CASE 
        WHEN order_id LIKE '%[^ -~]%' OR order_id = ' ' 
        THEN 1 ELSE 0 
    END) AS order_id乱码

FROM olist_order_items_dataset;
--====第3张清洗：只需要shipping_limit_date 从 NVARCHAR 转为 DATETIME
-- ============================================================
CREATE TABLE olist_order_items_clean AS
SELECT 
    order_id,
    order_item_id,
    product_id,
    seller_id,
    datetime(shipping_limit_date) AS shipping_limit_date,
    price,
    freight_value
FROM olist_order_items_dataset;
--======第4张olist_order_payments_dataset表数据验证
PRAGMA table_info(olist_order_payments_dataset);

SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT order_id || '-' || payment_sequential) AS 唯一组合数,
    COUNT(*) - COUNT(DISTINCT order_id || '-' || payment_sequential) AS 重复数,

    SUM(CASE WHEN order_id IS NULL OR order_id = '' THEN 1 ELSE 0 END) AS order_id为空,
    SUM(CASE WHEN payment_sequential IS NULL THEN 1 ELSE 0 END) AS payment_sequential为空,
    SUM(CASE WHEN payment_type IS NULL OR payment_type = '' THEN 1 ELSE 0 END) AS payment_type为空,
    SUM(CASE WHEN payment_installments IS NULL THEN 1 ELSE 0 END) AS payment_installments为空,
    SUM(CASE WHEN payment_value IS NULL THEN 1 ELSE 0 END) AS payment_value为空,

    SUM(CASE WHEN payment_value <= 0 THEN 1 ELSE 0 END) AS payment_value小于等于0,
    SUM(CASE WHEN payment_installments < 1 THEN 1 ELSE 0 END) AS 分期数小于1,

    SUM(CASE 
        WHEN order_id LIKE '%[^ -~]%' OR order_id = ' ' 
        THEN 1 ELSE 0 
    END) AS order_id乱码

FROM olist_order_payments_dataset;
-- ============================================================
-- 第4张表清洗：olist_order_payments_dataset
-- ============================================================

CREATE TABLE olist_order_payments_clean AS
SELECT *
FROM olist_order_payments_dataset
WHERE payment_value > 0
  AND payment_installments >= 1;

-- 第5张表olist_order_reviews_dataset数据验证
-- ============================================================
PRAGMA table_info(olist_order_reviews_dataset);

SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT review_id) AS 唯一评论数,
    COUNT(*) - COUNT(DISTINCT review_id) AS 重复数,

    SUM(CASE WHEN review_id IS NULL OR review_id = '' THEN 1 ELSE 0 END) AS review_id为空,
    SUM(CASE WHEN order_id IS NULL OR order_id = '' THEN 1 ELSE 0 END) AS order_id为空,
    SUM(CASE WHEN review_score IS NULL THEN 1 ELSE 0 END) AS review_score为空,
    SUM(CASE WHEN review_comment_title IS NULL THEN 1 ELSE 0 END) AS 评论标题为空,
    SUM(CASE WHEN review_comment_message IS NULL THEN 1 ELSE 0 END) AS 评论内容为空,

    SUM(CASE WHEN review_score NOT BETWEEN 1 AND 5 THEN 1 ELSE 0 END) AS 评分超出范围,

    SUM(CASE 
        WHEN review_id LIKE '%[^ -~]%' OR review_id = ' ' 
        THEN 1 ELSE 0 
    END) AS review_id乱码

FROM olist_order_reviews_dataset;
-- ============================================================
-- 第5张表清洗：olist_order_reviews_dataset
-- ============================================================

CREATE TABLE olist_order_reviews_clean AS
SELECT 
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    datetime(review_creation_date) AS review_creation_date,
    datetime(review_answer_timestamp) AS review_answer_timestamp
FROM olist_order_reviews_dataset
WHERE review_id IS NOT NULL 
  AND review_id != ''
  AND order_id IS NOT NULL
  AND order_id != ''
  AND review_score IS NOT NULL
  AND review_score BETWEEN 1 AND 5
GROUP BY review_id;

-- ============================================================
-- 第6张表验证：：olist_products_dataset
-- ============================================================
PRAGMA table_info(olist_products_dataset);
SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT product_id) AS 唯一商品数,
    COUNT(*) - COUNT(DISTINCT product_id) AS 重复数,

    SUM(CASE WHEN product_id IS NULL OR product_id = '' THEN 1 ELSE 0 END) AS product_id为空,
    SUM(CASE WHEN product_category_name IS NULL OR product_category_name = '' THEN 1 ELSE 0 END) AS 品类名为空,
    SUM(CASE WHEN product_weight_g IS NULL THEN 1 ELSE 0 END) AS 重量为空,
    SUM(CASE WHEN product_length_cm IS NULL THEN 1 ELSE 0 END) AS 长度为空,
    SUM(CASE WHEN product_height_cm IS NULL THEN 1 ELSE 0 END) AS 高度为空,
    SUM(CASE WHEN product_width_cm IS NULL THEN 1 ELSE 0 END) AS 宽度为空,

    SUM(CASE WHEN product_weight_g <= 0 THEN 1 ELSE 0 END) AS 重量小于等于0,
    SUM(CASE WHEN product_length_cm <= 0 THEN 1 ELSE 0 END) AS 长度小于等于0,
    SUM(CASE WHEN product_height_cm <= 0 THEN 1 ELSE 0 END) AS 高度小于等于0,
    SUM(CASE WHEN product_width_cm <= 0 THEN 1 ELSE 0 END) AS 宽度小于等于0,

    SUM(CASE 
        WHEN product_id LIKE '%[^ -~]%' OR product_id = ' ' 
        THEN 1 ELSE 0 
    END) AS product_id乱码

FROM olist_products_dataset;
-- ============================================================
-- 第6张表清洗：olist_products_dataset
-- ============================================================

CREATE TABLE olist_products_clean AS
SELECT *
FROM olist_products_dataset
WHERE product_id IS NOT NULL 
  AND product_id != ''
  AND product_length_cm > 0
  AND product_height_cm > 0
  AND product_width_cm > 0;
-- ============================================================
-- 第7张表验证：olist_sellers_dataset
PRAGMA table_info(olist_sellers_dataset);
SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT seller_id) AS 唯一卖家数,
    COUNT(*) - COUNT(DISTINCT seller_id) AS 重复数,

    SUM(CASE WHEN seller_id IS NULL OR seller_id = '' THEN 1 ELSE 0 END) AS seller_id为空,
    SUM(CASE WHEN seller_zip_code_prefix IS NULL OR seller_zip_code_prefix = '' THEN 1 ELSE 0 END) AS 邮编为空,
    SUM(CASE WHEN seller_city IS NULL OR seller_city = '' THEN 1 ELSE 0 END) AS 城市为空,
    SUM(CASE WHEN seller_state IS NULL OR seller_state = '' THEN 1 ELSE 0 END) AS 州为空,

    SUM(CASE 
        WHEN seller_id LIKE '%[^ -~]%' OR seller_id = ' ' 
        THEN 1 ELSE 0 
    END) AS seller_id乱码

FROM olist_sellers_dataset;
-- ============================================================
-- 第7张表清洗：olist_sellers_dataset
-- ============================================================

CREATE TABLE olist_sellers_clean AS
SELECT *
FROM olist_sellers_dataset;
-- ============================================================
-- 第8张表验证：olist_geolocation_dataset
PRAGMA table_info(olist_geolocation_dataset);

SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT geolocation_zip_code_prefix) AS 唯一邮编数,
    COUNT(*) - COUNT(DISTINCT geolocation_zip_code_prefix) AS 重复数,

    SUM(CASE WHEN geolocation_zip_code_prefix IS NULL OR geolocation_zip_code_prefix = '' THEN 1 ELSE 0 END) AS 邮编为空,
    SUM(CASE WHEN geolocation_lat IS NULL THEN 1 ELSE 0 END) AS 纬度为NULL,
    SUM(CASE WHEN geolocation_lng IS NULL THEN 1 ELSE 0 END) AS 经度为NULL,
    SUM(CASE WHEN geolocation_city IS NULL OR geolocation_city = '' THEN 1 ELSE 0 END) AS 城市为空,
    SUM(CASE WHEN geolocation_state IS NULL OR geolocation_state = '' THEN 1 ELSE 0 END) AS 州为空,

    SUM(CASE WHEN geolocation_lat NOT BETWEEN -90 AND 90 THEN 1 ELSE 0 END) AS 纬度超出范围,
    SUM(CASE WHEN geolocation_lng NOT BETWEEN -180 AND 180 THEN 1 ELSE 0 END) AS 经度超出范围,

    SUM(CASE 
        WHEN geolocation_zip_code_prefix LIKE '%[^ -~]%' OR geolocation_zip_code_prefix = ' ' 
        THEN 1 ELSE 0 
    END) AS 邮编乱码

FROM olist_geolocation_dataset;
-- ============================================================
-- 第8张表清洗：olist_geolocation_dataset
-- ============================================================

CREATE TABLE olist_geolocation_clean AS
SELECT *
FROM olist_geolocation_dataset;

-- ============================================================
-- 第9张表验证：product_category_name_translation
-- ============================================================
PRAGMA table_info(product_category_name_translation);

SELECT 
    COUNT(*) AS 总记录数,
    COUNT(DISTINCT product_category_name) AS 唯一葡萄牙语品类数,
    COUNT(*) - COUNT(DISTINCT product_category_name) AS 重复数,

    SUM(CASE WHEN product_category_name IS NULL OR product_category_name = '' THEN 1 ELSE 0 END) AS 葡萄牙语品类为空,
    SUM(CASE WHEN product_category_name_english IS NULL OR product_category_name_english = '' THEN 1 ELSE 0 END) AS 英语品类为空,

    SUM(CASE 
        WHEN product_category_name LIKE '%[^ -~]%' OR product_category_name = ' ' 
        THEN 1 ELSE 0 
    END) AS 葡萄牙语品类乱码

FROM product_category_name_translation;
-- ============================================================
-- 第9张表清洗：product_category_name_translation
-- ============================================================

CREATE TABLE product_category_name_translation_clean AS
SELECT *
FROM product_category_name_translation;

-- ============================================================
-- 1. MAU（每月活跃用户数）
-- ============================================================
SELECT 
    STRFTIME('%Y-%m', order_purchase_timestamp) AS 月份,
    COUNT(DISTINCT customer_id) AS 月活跃用户数,
    COUNT(DISTINCT order_id) AS 月订单数
FROM olist_orders_clean
WHERE order_status = 'delivered'
GROUP BY STRFTIME('%Y-%m', order_purchase_timestamp)
ORDER BY 月份;


-- ============================================================
-- 2. 用户下单时段分布
-- ============================================================
SELECT 
    STRFTIME('%H', order_purchase_timestamp) AS 小时,
    COUNT(DISTINCT order_id) AS 订单数
FROM olist_orders_clean
WHERE order_status = 'delivered'
GROUP BY STRFTIME('%H', order_purchase_timestamp)
ORDER BY 小时;


-- ============================================================
-- 3. GMV 按月
-- ============================================================
SELECT 
    STRFTIME('%Y-%m', o.order_purchase_timestamp) AS 月份,
    ROUND(SUM(p.payment_value), 2) AS GMV,
    COUNT(DISTINCT o.order_id) AS 订单数
FROM olist_orders_clean o
JOIN olist_order_payments_clean p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY STRFTIME('%Y-%m', o.order_purchase_timestamp)
ORDER BY 月份;
-- ============================================================
-- 4. 各州订单量与延迟率
-- ============================================================
SELECT 
    c.customer_state AS 州,
    COUNT(DISTINCT o.order_id) AS 订单数,
    ROUND(
        100.0 * SUM(CASE 
            WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date 
            THEN 1 ELSE 0 
        END) / COUNT(DISTINCT o.order_id), 
        1
    ) AS 延迟率百分比
FROM olist_orders_clean o
JOIN olist_customers_clean c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY 延迟率百分比 DESC;


-- ============================================================
-- 5. 订单数与延迟率按月变化
-- ============================================================
SELECT 
    STRFTIME('%Y-%m', o.order_purchase_timestamp) AS 月份,
    COUNT(DISTINCT o.order_id) AS 订单数,
    ROUND(
        100.0 * SUM(CASE 
            WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date 
            THEN 1 ELSE 0 
        END) / COUNT(DISTINCT o.order_id), 
        1
    ) AS 延迟率百分比
FROM olist_orders_clean o
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY STRFTIME('%Y-%m', o.order_purchase_timestamp)
ORDER BY 月份;


-- ============================================================
-- 6. 差评率与准时送达关系
-- ============================================================
SELECT 
    CASE 
        WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date 
        THEN '准时送达'
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date 
        THEN '延迟送达'
        ELSE '其他'
    END AS 配送状态,
    COUNT(DISTINCT o.order_id) AS 订单数,
    ROUND(
        100.0 * SUM(CASE WHEN r.review_score <= 3 THEN 1 ELSE 0 END) / COUNT(DISTINCT o.order_id), 
        1
    ) AS 差评率百分比,
    ROUND(AVG(r.review_score), 2) AS 平均评分
FROM olist_orders_clean o
JOIN olist_order_reviews_clean r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND r.review_score IS NOT NULL
GROUP BY 配送状态;
-- ============================================================
-- 7. 支付方式占比
-- ============================================================
SELECT 
    payment_type AS 支付方式,
    COUNT(DISTINCT order_id) AS 订单数,
    ROUND(
        100.0 * COUNT(DISTINCT order_id) / (SELECT COUNT(DISTINCT order_id) FROM olist_order_payments_clean), 
        1
    ) AS 订单占比
FROM olist_order_payments_clean
GROUP BY payment_type
ORDER BY 订单数 DESC;

--===8.商品总销售额前十
SELECT 
    COALESCE(t.product_category_name_english, p.product_category_name) AS 品类,
    COUNT(DISTINCT o.order_id) AS 订单数,
    ROUND(SUM(i.price), 2) AS 总销售额,
    ROUND(AVG(i.price), 2) AS 均价,
    COUNT(i.product_id) AS 销售件数
FROM olist_orders_clean o
JOIN olist_order_items_clean i ON o.order_id = i.order_id
JOIN olist_products_clean p ON i.product_id = p.product_id
LEFT JOIN product_category_name_translation_clean t 
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY t.product_category_name_english, p.product_category_name
ORDER BY 总销售额 DESC
LIMIT 10;

-- ============================================================

-- ============================================================
--：RFM 分析
-- ============================================================

-- 1 创建 RFM 基础表
DROP TABLE IF EXISTS user_rfm_base;

CREATE TABLE user_rfm_base AS
SELECT 
    o.customer_id,
    JULIANDAY('2018-8-29') - JULIANDAY(MAX(o.order_purchase_timestamp)) AS recency,
    COUNT(DISTINCT o.order_id) AS frequency,
    ROUND(SUM(p.payment_value), 2) AS monetary
FROM olist_orders_clean o
JOIN olist_order_payments_clean p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY o.customer_id;


-- 2 创建 RFM 分层表
-- ============================================================

DROP TABLE IF EXISTS user_rfm_base;

CREATE TABLE user_rfm_base AS
SELECT 
    o.customer_id,
    JULIANDAY('2018-08-29') - JULIANDAY(MAX(o.order_purchase_timestamp)) AS recency,
    COUNT(DISTINCT o.order_id) AS frequency,
    ROUND(SUM(p.payment_value), 2) AS monetary
FROM olist_orders_clean o
JOIN olist_order_payments_clean p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY o.customer_id;


-- ============================================================
-- 3查看 RFM 基础统计
-- ============================================================

SELECT 
    COUNT(*) AS 总用户数,
    ROUND(AVG(recency), 1) AS 平均R,
    ROUND(AVG(frequency), 1) AS 平均F,
    ROUND(AVG(monetary), 2) AS 平均M
FROM user_rfm_base;


-- ============================================================
-- 4创建 RFM 分层表
-- ============================================================

DROP TABLE IF EXISTS user_rfm_segments;

CREATE TABLE user_rfm_segments AS
SELECT 
    customer_id,
    recency,
    frequency,
    monetary,
    CASE 
        WHEN recency <= 30 THEN '高'
        WHEN recency <= 90 THEN '中'
        ELSE '低'
    END AS r_score,
    CASE 
        WHEN frequency >= 5 THEN '高'
        WHEN frequency >= 2 THEN '中'
        ELSE '低'
    END AS f_score,
    CASE 
        WHEN monetary >= 500 THEN '高'
        WHEN monetary >= 100 THEN '中'
        ELSE '低'
    END AS m_score
FROM user_rfm_base;


-- ============================================================
-- 5查看 RFM 分层结果
-- ============================================================

SELECT 
    r_score,
    f_score,
    m_score,
    COUNT(*) AS 用户数,
    ROUND(AVG(monetary), 2) AS 平均消费
FROM user_rfm_segments
GROUP BY r_score, f_score, m_score
ORDER BY 
    CASE r_score WHEN '高' THEN 1 WHEN '中' THEN 2 ELSE 3 END,
    CASE f_score WHEN '高' THEN 1 WHEN '中' THEN 2 ELSE 3 END,
    CASE m_score WHEN '高' THEN 1 WHEN '中' THEN 2 ELSE 3 END;

-- ============================================================
-- 6 RFM 各层级 + 品类热门指数
-- ============================================================

SELECT 
    s.r_score,
    s.f_score,
    s.m_score,
    CONCAT(s.r_score, s.f_score, s.m_score) AS RFM层级,
    t.product_category_name_english AS 品类,
    ROUND(SUM(i.price), 2) AS 品类消费总额,
    COUNT(DISTINCT o.order_id) AS 品类订单数,
    ROUND(AVG(r.review_score), 2) AS 品类平均评分,
    COUNT(DISTINCT s.customer_id) AS 层级用户数,
    ROUND(
        0.4 * (SUM(i.price) / NULLIF((SELECT SUM(price) FROM olist_order_items_clean WHERE order_id IN (SELECT order_id FROM olist_orders_clean WHERE order_status = 'delivered')), 0)) 
        + 0.3 * (COUNT(DISTINCT o.order_id) * 1.0 / NULLIF((SELECT COUNT(DISTINCT order_id) FROM olist_order_items_clean WHERE order_id IN (SELECT order_id FROM olist_orders_clean WHERE order_status = 'delivered')), 0))
        + 0.3 * (AVG(r.review_score) / 5.0),
        4
    ) AS 热门指数
FROM user_rfm_segments s
JOIN olist_orders_clean o ON s.customer_id = o.customer_id
JOIN olist_order_items_clean i ON o.order_id = i.order_id
JOIN olist_products_clean p ON i.product_id = p.product_id
LEFT JOIN product_category_name_translation_clean t 
    ON p.product_category_name = t.product_category_name
LEFT JOIN olist_order_reviews_clean r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND s.r_score IS NOT NULL
GROUP BY s.r_score, s.f_score, s.m_score, t.product_category_name_english
HAVING COUNT(DISTINCT o.order_id) >= 10
ORDER BY RFM层级 ASC, 热门指数 DESC;


