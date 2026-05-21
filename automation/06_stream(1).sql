-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 6: Change Data Capture — Stream
-- =============================================================================
-- A Snowflake Stream tracks INSERT, UPDATE, DELETE changes on RAW_BEER.
-- When new beer data is loaded, the stream captures it automatically.
-- The downstream Task reads from this stream to process only new records.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- Create stream on RAW_BEER to detect new records
CREATE OR REPLACE STREAM BEER_RAW_STREAM
  ON TABLE RAW_BEER
  COMMENT = 'CDC stream — detects new beer records loaded into RAW_BEER';

-- Verify stream created
SHOW STREAMS LIKE 'BEER_RAW_STREAM';

-- Check if stream currently has unprocessed data
SELECT SYSTEM$STREAM_HAS_DATA('BEER_RAW_STREAM') AS has_new_data;
