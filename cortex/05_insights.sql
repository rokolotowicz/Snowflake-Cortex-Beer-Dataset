-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 5: Business Insights from AI Results
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- -----------------------------------------------------------------------------
-- Sentiment distribution — how do beer descriptions skew overall?
-- -----------------------------------------------------------------------------
SELECT
    CASE
        WHEN sentiment_score >= 0.7  THEN '😀 Very Positive (0.7 to 1.0)'
        WHEN sentiment_score >= 0.4  THEN '🙂 Positive (0.4 to 0.7)'
        WHEN sentiment_score >= 0.0  THEN '😐 Neutral (0.0 to 0.4)'
        WHEN sentiment_score >= -0.4 THEN '😕 Negative (-0.4 to 0.0)'
        ELSE                              '😠 Very Negative (below -0.4)'
    END                          AS sentiment_band,
    COUNT(*)                     AS beer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM BEER_SENTIMENT
GROUP BY sentiment_band
ORDER BY MIN(sentiment_score) DESC;

-- -----------------------------------------------------------------------------
-- ABV vs Sentiment — do stronger beers have more negative descriptions?
-- -----------------------------------------------------------------------------
SELECT
    CASE
        WHEN abv < 4  THEN 'Session (<4%)'
        WHEN abv < 6  THEN 'Standard (4-6%)'
        WHEN abv < 8  THEN 'Strong (6-8%)'
        WHEN abv < 10 THEN 'Very Strong (8-10%)'
        ELSE               'Extreme (10%+)'
    END                          AS abv_band,
    COUNT(*)                     AS beer_count,
    ROUND(AVG(sentiment_score), 3) AS avg_sentiment
FROM BEER_SENTIMENT
WHERE abv IS NOT NULL
GROUP BY abv_band
ORDER BY avg_sentiment DESC;

-- -----------------------------------------------------------------------------
-- Organic vs Non-Organic sentiment comparison
-- -----------------------------------------------------------------------------
SELECT
    is_organic,
    COUNT(*)                       AS beer_count,
    ROUND(AVG(sentiment_score), 3) AS avg_sentiment
FROM BEER_SENTIMENT
WHERE is_organic IS NOT NULL
GROUP BY is_organic;

-- -----------------------------------------------------------------------------
-- Top categories by average sentiment
-- -----------------------------------------------------------------------------
SELECT
    category_name,
    COUNT(*)                       AS beer_count,
    ROUND(AVG(sentiment_score), 3) AS avg_sentiment
FROM BEER_SENTIMENT
WHERE category_name IS NOT NULL
GROUP BY category_name
HAVING COUNT(*) >= 20
ORDER BY avg_sentiment DESC;

-- -----------------------------------------------------------------------------
-- Retired vs Active beers sentiment
-- Do retired beers have worse descriptions?
-- -----------------------------------------------------------------------------
SELECT
    is_retired,
    COUNT(*)                       AS beer_count,
    ROUND(AVG(sentiment_score), 3) AS avg_sentiment
FROM BEER_SENTIMENT
WHERE is_retired IS NOT NULL
GROUP BY is_retired;
