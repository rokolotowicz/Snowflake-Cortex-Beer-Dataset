# 🍺 Snowflake Cortex AI — Beer Dataset POC

A proof of concept demonstrating **Snowflake Cortex AI** and **Data Management Automation** using the [Beer Dataset (2019)](https://github.com/philipperemy/beer-dataset) — 30,140 beer records ingested, analyzed, and automatically processed using Snowflake-native features. No AWS compute or external tooling required.

---

## 📋 Requirements Met

| Requirement | Feature Used | Status |
|---|---|---|
| Data Management Automation | Streams + Tasks | ✅ |
| AI/ML on operational data | Cortex SENTIMENT, SUMMARIZE | ✅ |
| Semi-structured data handling | VARIANT / JSON flattening | ✅ |
| Automated change detection | Snowflake Streams (CDC) | ✅ |
| Scheduled processing | Snowflake Tasks | ✅ |
| Cost-effective on AWS | Snowflake hosted on AWS us-east-1 | ✅ |

---

## 🏗️ Architecture

```
Beer Dataset (JSON files)
        │
        ▼
┌─────────────────────┐
│   Snowflake Stage   │  ← Internal stage, no S3 needed
│   @BEER_STAGE       │
└────────┬────────────┘
         │ COPY INTO
         ▼
┌─────────────────────┐
│   RAW_BEER          │  ← VARIANT column, raw JSON
│   (30,140 records)  │
└────────┬────────────┘
         │ Stream detects changes
         ▼
┌─────────────────────┐
│  BEER_RAW_STREAM    │  ← CDC stream
└────────┬────────────┘
         │ Task fires every 1 min
         ▼
┌─────────────────────┐
│   BEER_CLEAN        │  ← Flattened, typed columns
│   (22,514 records   │     (filtered: has description)
│   with descriptions)│
└────────┬────────────┘
         │ Cortex AI
         ▼
┌─────────────────────┐
│   BEER_SENTIMENT    │  ← AI sentiment score per beer
│   + SUMMARIZE       │     -1.0 (negative) to 1.0 (positive)
└─────────────────────┘
```

---

## 📂 Repository Structure

```
snowflake-cortex-beer-poc/
├── README.md
├── setup/
│   └── 01_setup.sql            ← Database, schema, warehouse, stage, table
├── data/
│   └── combine_beers.py        ← Script to merge 603 JSON files into one
├── cortex/
│   ├── 02_flatten.sql          ← Parse JSON into clean columns
│   ├── 03_sentiment.sql        ← Cortex SENTIMENT on beer descriptions
│   ├── 04_summarize.sql        ← Cortex SUMMARIZE examples
│   └── 05_insights.sql         ← Analytical queries on AI results
├── automation/
│   ├── 06_stream.sql           ← CDC stream on RAW_BEER
│   ├── 07_task.sql             ← Scheduled task to auto-flatten new data
│   └── 08_simulate.sql         ← Test insert to prove automation works
└── docs/
    └── architecture.md         ← Detailed architecture notes
```

---

## 🚀 Getting Started

### Prerequisites
- Snowflake account (AWS region recommended: `us-east-1`)
- Credit card added to account (required for Cortex AI functions)
- Docker (to run the Python combine script)

### Step 1 — Prepare the Data

```bash
# Clone the beer dataset
git clone https://github.com/philipperemy/beer-dataset.git

# Run inside Docker
docker run -it --name beer-poc -v $(pwd):/workspace python:3.11-slim bash

# Inside container
cd /workspace/beer-dataset
python /workspace/combine_beers.py
# Output: Total beer records: 30140
```

### Step 2 — Set Up Snowflake

Run `setup/01_setup.sql` in Snowsight (Snowflake's browser UI).

### Step 3 — Upload Data

In Snowsight: **Data → Databases → BEER_POC → RAW → Stages → BEER_STAGE → + Files**

Upload `all_beers.json`

### Step 4 — Load, Flatten, Analyze

Run SQL files in order:
```
setup/01_setup.sql
cortex/02_flatten.sql
cortex/03_sentiment.sql
cortex/04_summarize.sql
cortex/05_insights.sql
automation/06_stream.sql
automation/07_task.sql
automation/08_simulate.sql
```

---

## 🤖 Cortex AI Results

### Sentiment Analysis — Top Scoring Beer Styles

| Style | Beer Count | Avg Sentiment |
|---|---|---|
| Dortmunder / European-Style Export | 25 | 0.743 |
| American-Style Premium Lager | 120 | 0.711 |
| Semi-Sweet Mead | 17 | 0.699 |
| German-Style Oktoberfest | 48 | 0.693 |
| Vienna-Style Lager | 100 | 0.691 |

### Sentiment Analysis — Lowest Scoring Styles

| Style | Beer Count | Avg Sentiment |
|---|---|---|
| Belgian-Style Lambic | 12 | 0.240 |
| Dry Mead | 10 | 0.326 |
| Belgian-Style Gueuze Lambic | 27 | 0.373 |
| Wood- and Barrel-Aged Sour Beer | 211 | 0.417 |
| American-Style Sour Ale | 529 | 0.455 |

### Key Insight 💡
Sour, wild, and barrel-aged beers score lowest — not because they are bad, but because their descriptions use words like *"tart"*, *"funky"*, *"acidic"*, and *"barnyard"* which an AI sentiment model reads as negative. This highlights the importance of **domain-aware AI** and is a valuable finding for any production AI implementation.

### Summarization Example

| Beer | AI Summary |
|---|---|
| Schlitz Beer | Schlitz beer, brewed in the USA since 1849, is known for its timeless taste finished with Cascade, Mt. Hood, and Williamette hops — a refreshing icon of heritage and craftsmanship. |
| Beard of Zeus | A super hoppy American pale lager created using final runnings from the Peaches and Cream batch, heavily hopped with Zeus hops and lagered with bitter orange peel. |

---

## ⚙️ Automation Pipeline — Proven

The automation was validated by inserting a test record and confirming it automatically appeared in `BEER_CLEAN` within 60 seconds — zero manual intervention.

```
INSERT test record into RAW_BEER
        ↓
BEER_RAW_STREAM detects change  ✅
        ↓
FLATTEN_NEW_BEERS task fires    ✅  (every 1 minute)
        ↓
Record appears in BEER_CLEAN    ✅
        ↓
Zero manual steps required      ✅
```

---

## 💰 Cost Summary

| Component | Cost |
|---|---|
| Snowflake compute (X-Small, auto-suspend 60s) | ~$5–10 |
| Cortex SENTIMENT on 22,514 records | ~$5–10 |
| Cortex SUMMARIZE (sample) | ~$2–5 |
| Storage | ~$1–2 |
| **Total POC** | **~$15–30** |

---

## 🛠️ Snowflake Features Used

- **VARIANT** — native semi-structured JSON storage
- **COPY INTO** — bulk load from internal stage
- **Cortex SENTIMENT** — AI sentiment scoring in SQL
- **Cortex SUMMARIZE** — AI text summarization in SQL
- **Streams** — change data capture (CDC)
- **Tasks** — scheduled SQL automation
- **Snowsight** — browser-based UI, no external tools needed

---

## 📌 Notes

- All processing done inside Snowflake — no AWS account, EC2, Lambda, or S3 required
- Snowflake hosted on AWS `us-east-1` under the hood
- Dataset: [philipperemy/beer-dataset](https://github.com/philipperemy/beer-dataset) — 30,140 records, 603 JSON files, scraped from brewerydb.com in 2019
