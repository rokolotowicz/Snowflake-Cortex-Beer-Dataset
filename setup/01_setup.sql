-- =============================================================================
-- Snowflake Cortex Beer POC
-- Step 1: Environment Setup
-- =============================================================================

-- Use highest privilege role for setup
USE ROLE ACCOUNTADMIN;

-- Create dedicated database for the POC
CREATE DATABASE IF NOT EXISTS BEER_POC;

-- Create raw schema for ingestion layer
CREATE SCHEMA IF NOT EXISTS BEER_POC.RAW;

-- Create a cost-effective X-Small warehouse
-- Auto-suspend after 60 seconds of inactivity to minimise costs
CREATE WAREHOUSE IF NOT EXISTS BEER_WH
  WAREHOUSE_SIZE = 'X-SMALL'
  AUTO_SUSPEND   = 60
  AUTO_RESUME    = TRUE
  INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Beer POC warehouse - X-Small, auto-suspends after 60s';

-- Set context
USE DATABASE BEER_POC;
USE SCHEMA BEER_POC.RAW;
USE WAREHOUSE BEER_WH;

-- Create internal stage to hold uploaded JSON files
-- STRIP_OUTER_ARRAY handles the JSON array wrapper
CREATE STAGE IF NOT EXISTS BEER_STAGE
  FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE)
  COMMENT = 'Internal stage for beer JSON files';

-- Create raw table using VARIANT to store semi-structured JSON
-- loaded_at provides ingestion timestamp for auditing
CREATE TABLE IF NOT EXISTS RAW_BEER (
  raw_data  VARIANT,
  loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP()
);

-- Verify setup
SHOW WAREHOUSES LIKE 'BEER_WH';
SHOW STAGES     LIKE 'BEER_STAGE';
SHOW TABLES     LIKE 'RAW_BEER';

-- =============================================================================
-- NEXT STEP:
-- Upload all_beers.json via Snowsight UI:
-- Data -> Databases -> BEER_POC -> RAW -> Stages -> BEER_STAGE -> + Files
-- Then run cortex/02_flatten.sql
-- =============================================================================
