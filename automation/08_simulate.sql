-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 8: Simulate New Data — Prove Automation Works
-- =============================================================================
-- Insert a test beer record and verify it automatically appears
-- in BEER_CLEAN within 60 seconds — no manual steps required.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- -----------------------------------------------------------------------------
-- Step 1: Insert a test beer record into RAW_BEER
-- -----------------------------------------------------------------------------
INSERT INTO RAW_BEER (raw_data)
SELECT PARSE_JSON('{
    "id": "TEST001",
    "name": "POC Test Lager",
    "description": "A crisp and refreshing test beer brewed specifically to demonstrate automated data pipeline processing in Snowflake.",
    "abv": "5.0",
    "ibu": "20",
    "isOrganic": "N",
    "isRetired": "N",
    "status": "verified",
    "style": {
        "name": "American-Style Lager",
        "shortName": "American Lager",
        "category": {
            "name": "North American Lager"
        }
    },
    "createDate": "2024-01-01 00:00:00",
    "updateDate": "2024-01-01 00:00:00"
}');

-- Step 2: Confirm stream detected the new record (should return true)
SELECT SYSTEM$STREAM_HAS_DATA('BEER_RAW_STREAM') AS stream_has_data;

-- Step 3: Wait 60-90 seconds, then run this to confirm automation worked
SELECT beer_id, beer_name, style_name, abv
FROM BEER_CLEAN
WHERE beer_id = 'TEST001';

-- Step 4: Check task execution history to see when it fired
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
LIMIT 5;

-- =============================================================================
-- Expected result after 60 seconds:
-- TEST001 | POC Test Lager | American-Style Lager | 5
-- This proves the full automation pipeline is working end to end.
-- =============================================================================
