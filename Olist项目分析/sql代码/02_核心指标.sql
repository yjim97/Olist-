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