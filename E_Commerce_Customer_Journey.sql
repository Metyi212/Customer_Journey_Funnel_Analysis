SELECT * FROM db..customer_journey;

WITH funnel_stages AS (
	SELECT
		COUNT(DISTINCT CASE WHEN e.[PageType]='product_page' THEN e.[UserID] END) AS stage_1_views,
		COUNT(DISTINCT CASE WHEN e.[PageType]='cart' THEN e.[UserID] END) AS stage_2_cart,
		COUNT(DISTINCT CASE WHEN e.[PageType]='checkout' THEN e.[UserID] END) AS stage_3_checkout,
		COUNT(DISTINCT CASE WHEN e.[PageType]='confirmation' THEN e.[UserID] END) AS stage_4_confirmation
	FROM db..customer_journey e
	WHERE TRY_CONVERT(DATETIME, e.[Timestamp]) >= DATEADD(DAY, -244, GETDATE())
)

SELECT 
	stage_1_views,
	stage_2_cart,
	ROUND(stage_2_cart * 100.0 / stage_1_views, 2) AS view_to_cart_rate,
	stage_3_checkout,
	ROUND(stage_3_checkout * 100.0 / stage_2_cart, 2) AS cart_to_checkout_rate,
	stage_4_confirmation,
	ROUND(stage_4_confirmation * 100.0 / stage_3_checkout, 2) AS checkout_to_confirmation_rate,
	ROUND(stage_4_confirmation * 100.0 / stage_1_views, 2) AS overall_conversion_rate
FROM funnel_stages;

WITH source_funnel AS (
	SELECT
		ReferralSource,
		COUNT(DISTINCT CASE WHEN e.[PageType]='product_page' THEN e.[UserID] END) AS views,
		COUNT(DISTINCT CASE WHEN e.[PageType]='cart' THEN e.[UserID] END) AS carts,
		COUNT(DISTINCT CASE WHEN e.[PageType]='checkout' THEN e.[UserID] END) AS checkouts,
		COUNT(DISTINCT CASE WHEN e.[PageType]='confirmation' THEN e.[UserID] END) AS confirmations
	FROM db..customer_journey e
	WHERE TRY_CONVERT(DATETIME, e.[Timestamp]) >= DATEADD(DAY, -244, GETDATE())
	GROUP BY ReferralSource
)

SELECT 
	ReferralSource,
	views,
	carts,
	checkouts,
	ROUND(carts*100.0/views, 2) AS cart_conversion_rate,
	ROUND(checkouts*100.0/views, 2) AS checkout_conversion_rate,
	ROUND(checkouts*100.0/carts, 2) AS cart_to_checkout_conversion_rate
FROM source_funnel;



WITH journey AS (
	SELECT
		UserID,
		MIN(CASE WHEN [PageType]='product_page' THEN Timestamp END ) AS view_time,
		MIN(CASE WHEN [PageType]='cart' THEN Timestamp END ) AS cart_time,
		MIN(CASE WHEN [PageType]='checkout' THEN Timestamp END ) AS checkout_time,
		MIN(CASE WHEN [PageType]='confirmation' THEN Timestamp END ) AS confirmation_time
	FROM db..customer_journey 
	GROUP By UserID
	HAVING MIN(CASE WHEN [PageType]='confirmation' THEN Timestamp END) IS NOT NULL
)

SELECT 
	COUNT(*) AS converted_customers,
	ROUND(AVG(DATEDIFF(MINUTE, view_time, cart_time) * 1.0), 2) AS avg_view_to_cart_minutes,
	ROUND(AVG(DATEDIFF(MINUTE, cart_time, checkout_time) * 1.0), 2) AS avg_cart_to_checkout_minutes,
	ROUND(AVG(DATEDIFF(MINUTE, checkout_time, confirmation_time) * 1.0), 2) AS avg_checkout_to_conf_minutes,
	ROUND(AVG(DATEDIFF(MINUTE, view_time, confirmation_time) * 1.0), 2) AS avg_total_journey_minutes
FROM journey;

-- 
SELECT 
FORMAT(Timestamp, 'yyyy-MMM') as order_date,
COUNT(DISTINCT UserID) as total_customers
FROM db..customer_journey
WHERE Purchased = 1
GROUP BY FORMAT(Timestamp, 'yyyy-MMM')
ORDER BY total_customers DESC;

WITH whole_analysis AS(
 SELECT
	Country,
	COUNT(DISTINCT UserID) as total_customers
 FROM db..customer_journey
 WHERE Purchased = 1
 GROUP BY Country
)

SELECT *,
	SUM(total_customers) OVER () overall_sales,
	CONCAT(ROUND((CAST(total_customers AS FLOAT) / SUM(total_customers) OVER ())*100,2), '%') AS percentage_of_total
FROM whole_analysis
ORDER BY total_customers DESC;











