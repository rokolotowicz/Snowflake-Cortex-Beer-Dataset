-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 4: AI Summarization
-- =============================================================================
-- Cortex SUMMARIZE generates a concise one-paragraph summary of each
-- beer description using an LLM — entirely in SQL.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- -----------------------------------------------------------------------------
-- Summarize high-sentiment American Lagers
-- Great for demo: shows AI condensing long descriptions into clean summaries
-- -----------------------------------------------------------------------------
SELECT
    beer_name,
    style_name,
    ROUND(sentiment_score, 2)               AS sentiment,
    SNOWFLAKE.CORTEX.SUMMARIZE(description) AS ai_summary
FROM BEER_SENTIMENT
WHERE style_name = 'American-Style Lager'
  AND sentiment_score > 0.8
LIMIT 5;

-- -----------------------------------------------------------------------------
-- Summarize the most negatively described beers
-- Interesting: AI summary often reveals WHY the sentiment is low
-- -----------------------------------------------------------------------------
SELECT
    beer_name,
    style_name,
    ROUND(sentiment_score, 2)               AS sentiment,
    SNOWFLAKE.CORTEX.SUMMARIZE(description) AS ai_summary
FROM BEER_SENTIMENT
ORDER BY sentiment_score ASC
LIMIT 5;

-- -----------------------------------------------------------------------------
-- Side-by-side: original description vs AI summary
-- Shows the compression power of Cortex SUMMARIZE
-- -----------------------------------------------------------------------------
SELECT
    beer_name,
    style_name,
    LENGTH(description)                     AS original_length_chars,
    SNOWFLAKE.CORTEX.SUMMARIZE(description) AS ai_summary,
    LENGTH(SNOWFLAKE.CORTEX.SUMMARIZE(description)) AS summary_length_chars
FROM BEER_CLEAN
WHERE style_name = 'Imperial or Double India Pale Ale'
  AND description IS NOT NULL
LIMIT 5;
