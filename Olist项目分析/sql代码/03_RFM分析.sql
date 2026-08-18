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