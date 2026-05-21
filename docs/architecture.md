# Architecture — Snowflake Cortex Beer POC

## Overview

This POC runs entirely within Snowflake, hosted on AWS `us-east-1`. No AWS account,
EC2, Lambda, S3 bucket, or IAM role is required. All compute, storage, AI/ML
functions, and automation are Snowflake-native.

---

## Infrastructure

| Component | Technology | Notes |
|---|---|---|
| Cloud provider | AWS us-east-1 | Snowflake-managed, no AWS console access needed |
| Compute | Snowflake X-Small warehouse | Auto-suspends after 60s idle |
| Storage | Snowflake internal stage + tables | No S3 required |
| AI/ML | Snowflake Cortex | LLM functions called via SQL |
| Automation | Snowflake Streams + Tasks | Serverless, no orchestration tool needed |
| UI | Snowsight (browser) | No local tooling required |

---

## Data Flow

```
Beer Dataset (GitHub)
        │
        │  git clone + combine_beers.py (Docker / Linux)
        │  603 JSON files → all_beers.json (30,140 records)
        ▼
┌──────────────────────────────────────────────────────┐
│                  SNOWFLAKE (AWS us-east-1)            │
│                                                      │
│  @BEER_STAGE  ←── Upload via Snowsight UI            │
│       │                                              │
│       │  COPY INTO (STRIP_OUTER_ARRAY = TRUE)        │
│       ▼                                              │
│   RAW_BEER  (VARIANT column, raw JSON)               │
│       │                                              │
│       ├──── CTAS flatten ────────────────────────┐   │
│       │                                          │   │
│       │  CDC Stream                              │   │
│       ▼                                          ▼   │
│  BEER_RAW_STREAM          BEER_CLEAN (22,514 rows)   │
│       │                        │                     │
│       │  Task (1 min schedule) │  Cortex AI           │
│       └──── auto-inserts ──────┘       │             │
│                                        ▼             │
│                              BEER_SENTIMENT          │
│                              + SUMMARIZE()           │
└──────────────────────────────────────────────────────┘
```

---

## Layer Details

### 1. Data Preparation (outside Snowflake)

The Beer Dataset ships as 603 individual JSON files, each representing one page
of a paginated API response. Structure of each file:

```json
{
  "currentPage": 1,
  "numberOfPages": 603,
  "totalResults": 30140,
  "data": [ { "id": "...", "name": "...", "description": "..." }, ... ],
  "status": "success"
}
```

`combine_beers.py` iterates all files, extracts the `data` array from each, and
merges them into a single `all_beers.json` for upload. Run inside Docker to avoid
any local Python dependency.

### 2. Ingestion Layer — RAW_BEER

Raw JSON is loaded into a single `VARIANT` column. This preserves the full
nested structure (style, category, glass, srm, labels) without any upfront schema
design. Snowflake's semi-structured storage handles this natively.

```sql
CREATE TABLE RAW_BEER (
  raw_data  VARIANT,
  loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP()
);
```

The `loaded_at` column provides an ingestion audit timestamp for every record.

### 3. Transformation Layer — BEER_CLEAN

The VARIANT column is flattened into typed columns using Snowflake's colon
navigation syntax:

```sql
raw_data:style:category:name::STRING AS category_name
```

Only beers with descriptions are included (`WHERE raw_data:description IS NOT NULL`)
since Cortex AI functions require text input. This reduces 30,140 raw records to
22,514 clean records.

### 4. AI/ML Layer — Cortex AI

Two Cortex functions are applied in pure SQL — no Python, no model training,
no external API calls:

| Function | Input | Output |
|---|---|---|
| `SNOWFLAKE.CORTEX.SENTIMENT()` | Beer description text | Float: -1.0 to +1.0 |
| `SNOWFLAKE.CORTEX.SUMMARIZE()` | Beer description text | String: condensed summary |

Cortex runs server-side inside Snowflake's infrastructure. Results are stored as
regular table columns queryable with standard SQL.

**Key finding:** Sour, wild, and barrel-aged beers score lowest on sentiment
(Belgian Lambic: 0.24, Gueuze: 0.37) because their descriptions use words like
"tart", "funky", "acidic", and "barnyard" which an LLM interprets as negative.
These are desirable characteristics to craft beer consumers. This highlights the
importance of domain-aware AI and is a realistic finding for any production AI
implementation.

### 5. Automation Layer — Stream + Task

#### Stream (CDC)
`BEER_RAW_STREAM` is a Snowflake Stream attached to `RAW_BEER`. It tracks every
INSERT, UPDATE, and DELETE at the row level using Snowflake's internal change
tracking. No additional configuration or polling is required.

```sql
CREATE STREAM BEER_RAW_STREAM ON TABLE RAW_BEER;
```

#### Task
`FLATTEN_NEW_BEERS` is a Snowflake Task that runs on a 1-minute schedule. The
`WHEN` clause checks the stream before executing — if no new data exists the
task skips execution entirely, consuming zero compute credits.

```
Schedule fires every 1 minute
        │
        ▼
SYSTEM$STREAM_HAS_DATA('BEER_RAW_STREAM')?
        │
   NO ──┘  (skip, no credits used)
        │
   YES ──► INSERT INTO BEER_CLEAN
           FROM BEER_RAW_STREAM
           (only new rows, already typed and filtered)
```

**Proof of automation:** A test record (`TEST001 — POC Test Lager`) was inserted
into `RAW_BEER`. Within 60 seconds, without any manual intervention, it appeared
in `BEER_CLEAN` — confirming the full pipeline is operational.

---

## Cost Model

| Component | Usage during POC | Estimated cost |
|---|---|---|
| BEER_WH (X-Small) | ~2–3 hours active, auto-suspend 60s | ~$5–10 |
| Cortex SENTIMENT on 22,514 rows | ~500K tokens | ~$5–10 |
| Cortex SUMMARIZE (sample queries) | ~50K tokens | ~$2–5 |
| Snowflake storage | ~50MB compressed | ~$1–2 |
| **Total** | | **~$15–30** |

All within the $400 free trial credit allocation.

---

## Design Decisions

**Why no S3?**
Snowflake internal stages are sufficient for a POC. Connecting to S3 adds IAM
role configuration, bucket policies, and cross-account trust — unnecessary
complexity for demonstrating the AI/ML and automation capabilities.

**Why X-Small warehouse?**
The beer dataset is 30,140 records — small enough that an X-Small warehouse
completes all queries in seconds. Auto-suspend at 60 seconds means the warehouse
is idle (and not billing) for the majority of the POC duration.

**Why VARIANT instead of a typed table at ingestion?**
Loading raw JSON into VARIANT first is a standard ELT pattern. It preserves all
source fields including nested ones (labels, srm, glass) that may be useful later,
without requiring a schema decision upfront. The transformation into typed columns
happens in a separate step once the data structure is understood.

**Why Streams + Tasks instead of Dynamic Tables?**
Streams + Tasks make the automation mechanism explicit and visible — ideal for a
POC where the goal is to demonstrate the capability. Dynamic Tables are better
suited for production where declarative refresh is preferred over explicit task
management.

---

## Repository Structure

```
snowflake-cortex-beer-poc/
├── README.md                        ← Project overview and results
├── setup/
│   └── 01_setup.sql                 ← Database, schema, warehouse, stage, table
├── data/
│   └── combine_beers.py             ← Merges 603 JSON files into all_beers.json
├── cortex/
│   ├── 02_flatten.sql               ← COPY INTO + CTAS to flatten JSON
│   ├── 03_sentiment.sql             ← Cortex SENTIMENT on all descriptions
│   ├── 04_summarize.sql             ← Cortex SUMMARIZE examples
│   └── 05_insights.sql              ← Business insight queries on AI results
├── automation/
│   ├── 06_stream.sql                ← CDC stream creation
│   ├── 07_task.sql                  ← Scheduled task creation and monitoring
│   └── 08_simulate.sql              ← Test insert to prove pipeline end-to-end
├── docs/
│   └── architecture.md              ← This file
└── screenshots/
    ├── architecture.svg             ← Pipeline architecture diagram
    └── sentiment_by_style.svg       ← Sentiment results bar chart
```

---

## Prerequisites

- Snowflake trial account (select AWS region at signup)
- Credit card added to account (required to unlock Cortex AI functions)
- Docker (to run `combine_beers.py` without a local Python install)
- A browser (Snowsight UI — no CLI tools required)
