-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 3: AI Sentiment Analysis
-- =============================================================================
-- Cortex SENTIMENT scores each beer description from -1.0 (negative)
-- to +1.0 (positive). Runs entirely in SQL — no Python, no ML pipeline.
-- Requires: credit card added to Snowflake account
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- -----------------------------------------------------------------------------
-- Run Cortex SENTIMENT on all 22,514 beer descriptions
-- Note: Takes 1-2 minutes to process all records
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE BEER_SENTIMENT AS
SELECT
    beer_id,
    beer_name,
    style_name,
    category_name,
    abv,
    ibu,
    description,
    SNOWFLAKE.CORTEX.SENTIMENT(description) AS sentiment_score
FROM BEER_CLEAN;

-- Verify
SELECT COUNT(*) AS total_scored FROM BEER_SENTIMENT;

-- -----------------------------------------------------------------------------
-- Top 10 most positively described beers
-- -----------------------------------------------------------------------------
SELECT
    beer_name,
    style_name,
    ROUND(sentiment_score, 2) AS sentiment,
    LEFT(description, 120)    AS description_preview
FROM BEER_SENTIMENT
ORDER BY sentiment_score DESC
LIMIT 10;

-- -----------------------------------------------------------------------------
-- Bottom 10 — most negatively described beers
-- (Often aggressive names or sour/tart language)
-- -----------------------------------------------------------------------------
SELECT
    beer_name,
    style_name,
    category_name,
    abv,
    ROUND(sentiment_score, 2) AS sentiment
FROM BEER_SENTIMENT
ORDER BY sentiment_score ASC
LIMIT 10;

-- -----------------------------------------------------------------------------
-- Average sentiment by beer style (min 10 beers per style)
-- Shows which styles use the most positive marketing language
-- -----------------------------------------------------------------------------
SELECT
    style_name,
    COUNT(*)                        AS beer_count,
    ROUND(AVG(sentiment_score), 3)  AS avg_sentiment,
    ROUND(MIN(sentiment_score), 3)  AS min_sentiment,
    ROUND(MAX(sentiment_score), 3)  AS max_sentiment
FROM BEER_SENTIMENT
WHERE style_name IS NOT NULL
GROUP BY style_name
HAVING COUNT(*) >= 10
ORDER BY avg_sentiment DESC
LIMIT 15;

-- -----------------------------------------------------------------------------
-- Lowest scoring styles
-- Key insight: sour/wild/barrel-aged score low due to "tart", "funky",
-- "acidic" language — desirable to beer drinkers but negative to AI
-- -----------------------------------------------------------------------------
SELECT
    style_name,
    COUNT(*)                        AS beer_count,
    ROUND(AVG(sentiment_score), 3)  AS avg_sentiment
FROM BEER_SENTIMENT
WHERE style_name IS NOT NULL
GROUP BY style_name
HAVING COUNT(*) >= 10
ORDER BY avg_sentiment ASC
LIMIT 10;
