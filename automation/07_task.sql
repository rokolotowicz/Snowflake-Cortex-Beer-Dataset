-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 7: Automated Processing — Task
-- =============================================================================
-- A Snowflake Task runs on a schedule (every 1 minute here).
-- It only executes when the stream has new data — cost-efficient.
-- New raw beer records are automatically flattened into BEER_CLEAN.
-- Zero manual intervention required after setup.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- -----------------------------------------------------------------------------
-- Create the automation task
-- WHEN clause prevents the task running on empty streams (saves cost)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TASK FLATTEN_NEW_BEERS
  WAREHOUSE = BEER_WH
  SCHEDULE  = '1 MINUTE'
  COMMENT   = 'Auto-flattens new beer JSON records from RAW_BEER into BEER_CLEAN'
WHEN
  SYSTEM$STREAM_HAS_DATA('BEER_RAW_STREAM')
AS
INSERT INTO BEER_CLEAN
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
FROM BEER_RAW_STREAM
WHERE raw_data:description::STRING IS NOT NULL;

-- -----------------------------------------------------------------------------
-- IMPORTANT: Tasks are created in SUSPENDED state — must resume manually
-- -----------------------------------------------------------------------------
ALTER TASK FLATTEN_NEW_BEERS RESUME;

-- Verify task is now active (state should be 'started')
SHOW TASKS LIKE 'FLATTEN_NEW_BEERS';

-- Monitor task execution history
SELECT
    NAME,
    STATE,
    SCHEDULED_TIME,
    COMPLETED_TIME,
    ERROR_MESSAGE
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
    TASK_NAME => 'FLATTEN_NEW_BEERS'
))
ORDER BY SCHEDULED_TIME DESC
LIMIT 10;
