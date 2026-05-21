-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 2: Load and Flatten JSON
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- -----------------------------------------------------------------------------
-- Load raw JSON from stage into RAW_BEER table
-- STRIP_OUTER_ARRAY unwraps the top-level array so each beer = one row
-- -----------------------------------------------------------------------------
COPY INTO RAW_BEER (raw_data)
FROM @BEER_STAGE/all_beers.json
FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE);

-- Verify load
SELECT COUNT(*) AS total_raw_records FROM RAW_BEER;

-- Preview one raw record
SELECT raw_data FROM RAW_BEER LIMIT 1;

-- -----------------------------------------------------------------------------
-- Flatten VARIANT JSON into typed columns
-- Snowflake colon syntax navigates nested JSON: raw_data:style:name
-- Only include beers WITH descriptions (needed for Cortex AI functions)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE BEER_CLEAN AS
SELECT
    raw_data:id::STRING                      AS beer_id,
    raw_data:name::STRING                    AS beer_name,
    raw_data:description::STRING             AS description,
    raw_data:abv::FLOAT                      AS abv,
    raw_data:ibu::FLOAT                      AS ibu,
    raw_data:isOrganic::STRING               AS is_organic,
    raw_data:isRetired::STRING               AS is_retired,
    raw_data:status::STRING                  AS status,
    raw_data:style:name::STRING              AS style_name,
    raw_data:style:shortName::STRING         AS style_short_name,
    raw_data:style:category:name::STRING     AS category_name,
    raw_data:available:name::STRING          AS availability,
    raw_data:glass:name::STRING              AS glass_type,
    raw_data:originalGravity::FLOAT          AS original_gravity,
    raw_data:srm:name::STRING                AS srm,
    raw_data:createDate::TIMESTAMP           AS create_date,
    raw_data:updateDate::TIMESTAMP           AS update_date,
    loaded_at
FROM RAW_BEER
WHERE raw_data:description::STRING IS NOT NULL;

-- Verify: expect ~22,514 records (beers with descriptions)
SELECT COUNT(*) AS beers_with_descriptions FROM BEER_CLEAN;

-- Preview flattened columns
SELECT
    beer_name,
    style_name,
    category_name,
    abv,
    ibu,
    LEFT(description, 100) AS description_preview
FROM BEER_CLEAN
LIMIT 10;
