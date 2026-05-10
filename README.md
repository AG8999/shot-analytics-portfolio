# Shot Performance Analytics

**End-to-end Data Engineering and BI Implementation**

A complete analytics workflow that transforms 30,697 raw, messy basketball shot records into interactive Power BI insights using **Snowflake**, **SQL**, and a **Star Schema** data model.

[![Live Dashboard](https://img.shields.io/badge/Power%20BI-Live%20Dashboard-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)](https://app.powerbi.com/view?r=eyJrIjoiMmMzMDJkMDQtZDNkMi00Y2Y5LWJiMzgtM2M5NjkyMTFiYjY0IiwidCI6IjMyYzcyYWI0LWFmYTUtNGVlNy05MjIyLWI3ZjhmYjM4ZDA2ZiJ9&pageName=28d426f888ee95ec6799)

---

## Table of Contents

- [Project Overview](#project-overview)
- [Live Dashboard](#live-dashboard)
- [Architecture](#architecture)
- [Repo Structure](#repo-structure)
- [Dataset](#dataset)
- [Data Quality Challenges](#data-quality-challenges)
- [Snowflake Pipeline — SQL Scripts](#snowflake-pipeline--sql-scripts)
- [Feature Engineering](#feature-engineering)
- [Data Modelling — Star Schema](#data-modelling--star-schema)
- [Presentation Walkthrough](#presentation-walkthrough)
- [Tech Stack](#tech-stack)
- [Future Enhancements](#future-enhancements)
- [Author](#author)

---

## Project Overview

This project delivers a production-style data pipeline and BI solution built on a real-world sports dataset. The goal was to go beyond surface-level reporting and implement a structured, repeatable analytics workflow:

- Identify shot performance patterns by zone, time, and opponent
- Clean and standardise heavily flawed raw data (60% nulls in some columns, duplicate column variants, mixed types)
- Engineer contextual features for richer BI analysis
- Model data using a **Star Schema** in Power BI for performant, multi-dimensional slicing
- Deliver an interactive published dashboard

This covers the full stack: Snowflake setup, raw ingestion via staged CSV, data quality assessment, deduplication, type casting, null handling, feature engineering, dimensional modelling, and BI delivery.

---

## Live Dashboard

**Open the published Power BI dashboard:**

[https://app.powerbi.com/view?r=eyJrIjoiMmMzMDJkMDQtZDNkMi00Y2Y5LWJiMzgtM2M5NjkyMTFiYjY0IiwidCI6IjMyYzcyYWI0LWFmYTUtNGVlNy05MjIyLWI3ZjhmYjM4ZDA2ZiJ9&pageName=28d426f888ee95ec6799](https://app.powerbi.com/view?r=eyJrIjoiMmMzMDJkMDQtZDNkMi00Y2Y5LWJiMzgtM2M5NjkyMTFiYjY0IiwidCI6IjMyYzcyYWI0LWFmYTUtNGVlNy05MjIyLWI3ZjhmYjM4ZDA2ZiJ9&pageName=28d426f888ee95ec6799)

The dashboard enables:
- Opponent-wise shot performance breakdown
- Court zone heatmap analysis
- Time-phase efficiency comparisons (Early / Mid / Late game)
- Season trend tracking across multiple years
- Shot type and distance distribution

To explore locally, open `Dashboard_Man-Utd_.pbix` in **Power BI Desktop**.

---

## Architecture

The pipeline follows a **Medallion Architecture** (Bronze / Silver / Gold) implemented in Snowflake, with Power BI connected to the Gold analytical layer.

```
Raw CSV  (yds_data.csv — 30,697 records, 27 columns)
    |
    v  01_setup.sql — Database, schemas, file format, stage
Bronze Layer   02_load_raw_data.sql — COPY INTO SHOTS_RAW
    |
    v  03_cleaning_and_analysis.sql — Deduplicate, cast types, engineer features
Silver Layer   SHOTS_CLEAN table
    |
    v  04_analytics_view.sql — Filter known outcomes
Gold Layer     SHOTS_ANALYTICS view
    |
    v  Star Schema (Power BI data model)
Power BI Dashboard
```

![Methodology Pipeline](assets/slides/slide-03.jpg)

---

## Repo Structure

```
shot-performance-analytics/
│
├── README.md
├── data_dictionary.md
├── .gitignore
│
├── Dashboard_Man-Utd_.pbix          # Power BI file (open in Power BI Desktop)
├── presentation.pptx                # Project presentation deck
│
├── Case_Study/
│   ├── Bronze/
│   │   ├── 01_setup.sql             # DB + schema + stage + file format creation
│   │   └── 02_load_raw_data.sql     # SHOTS_RAW table + COPY INTO from stage
│   │
│   ├── Silver Layer/
│   │   └── 03_cleaning_and_analysis.sql   # Dedup, type cast, feature engineering → SHOTS_CLEAN
│   │
│   ├── Gold Layer/
│   │   └── 04_analytics_view.sql    # SHOTS_ANALYTICS + ISOLATED_DATA views
│   │
│   └── datasets/
│       └── yds_data.csv             # Raw source dataset (30,697 records)
│
└── assets/
    └── slides/                      # Presentation slide screenshots
        ├── slide-01.jpg
        └── ...slide-15.jpg
```

---

## Dataset

**File:** `Case_Study/datasets/yds_data.csv`

| Metric | Value |
|---|---|
| Total Records | 30,697 |
| Total Columns | 27 |
| Null-sensitive Columns | 22 |
| Categorical Columns | 14 |
| Numerical Columns | 11 |
| Date Columns | 2 |

![Dataset Overview](assets/slides/slide-04.jpg)

> **Domain Note:** Although the dataset references a football club name, the coordinate system (`location_x`, `location_y`), shot ranges, and field dimensions map precisely to **basketball court geometry** — confirmed by X-axis symmetry around 0, Y-axis scaling to full court length (~94ft), and standard shooting zone boundaries.

See [`data_dictionary.md`](data_dictionary.md) for full column definitions, null handling decisions, and engineered feature documentation.

---

## Data Quality Challenges

### Missing Values

![Data Quality Assessment](assets/slides/slide-05.jpg)

| Column | Null Count | % Null | Impact |
|---|---|---|---|
| `DATE_OF_GAME` | 18,486 | ~60% | Season mapping broken |
| `TYPE_OF_COMBINED_SHOT` | 15,417 | ~50% | Shot classification gap |
| `TYPE_OF_SHOT` | 15,280 | ~49% | Shot categorisation gap |
| `IS_GOAL` | 6,268 | ~20% | Target KPI — isolated into separate view |
| `GAME_SEASON` | 5,862 | ~19% | Dimension join risk |
| `LOCATION_X` | 1,461 | ~5% | Spatial analysis — flagged via `has_coordinates` |
| `LOCATION_Y` | 1,540 | ~5% | Court heatmap — flagged via `has_coordinates` |

### Duplicate Columns

![Duplicate Column Analysis](assets/slides/slide-06.jpg)

Five structurally duplicated column pairs were identified. Min/max range analysis determined which variant was valid. Invalid variants were dropped using `ALTER TABLE ... DROP COLUMN`:

| Attribute | Valid Version | Invalid Duplicate | Decision |
|---|---|---|---|
| Remaining Minutes | `_1`: range 0-9 | `_2`: range 0-99.6 | Dropped `_2`, renamed `_1` |
| Remaining Seconds | `_1`: range 0-9 | `_2`: range 0-99.8 | Dropped `_2`, renamed `_1` |
| Power of Shot | `_1`: scale 1-7 | `_2`: range 1-99.6 | Dropped `_2`, renamed `_1` |
| Shot Distance | `_1`: 20-94 ft | `_2`: 9.4-114.7 | Dropped `_2`, renamed `_1` |
| Knockout Match | `_1`: 0 or 1 | `_2`: 0-99.9 | Dropped `_2`, renamed `_1` |

---

## Snowflake Pipeline — SQL Scripts

### `01_setup.sql` — Bronze: Environment Setup

```sql
CREATE DATABASE YDS_DB;
CREATE SCHEMA YDS_DB.RAW;
CREATE SCHEMA YDS_DB.STAGING;
CREATE SCHEMA YDS_DB.MART;

CREATE FILE FORMAT CSV_FORMAT
    TYPE = 'CSV'
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('NULL', '');

CREATE STAGE YDS_STAGE
    FILE_FORMAT = CSV_FORMAT;
```

Creates the database, three schemas (RAW / STAGING / MART), a reusable CSV file format, and the internal stage for CSV upload.

---

### `02_load_raw_data.sql` — Bronze: Raw Ingestion

```sql
CREATE OR REPLACE TABLE SHOTS_RAW ( ... );  -- All 27 columns as STRING

COPY INTO SHOTS_RAW
FROM @YDS_DB.RAW.YDS_STAGE
FILE_FORMAT = (TYPE = 'CSV' SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"')
ON_ERROR = 'CONTINUE';
```

All columns ingested as `STRING` to preserve raw data fidelity. `ON_ERROR = 'CONTINUE'` allows partial loads without failing the entire job.

---

### `03_cleaning_and_analysis.sql` — Silver: Clean + Transform

This is the core transformation script. Key steps:

**1. Drop invalid duplicate columns**
```sql
ALTER TABLE SHOTS_RAW
DROP COLUMN remaining_min_2, remaining_sec_2, power_of_shot_2,
            distance_of_shot_2, knockout_match_2;
```

**2. Rename valid columns and cast types**
```sql
CREATE OR REPLACE TABLE SHOTS_CLEAN AS
SELECT
    TRY_TO_NUMBER(NULLIF(TRIM(match_event_id), ''))   AS match_event_id,
    TRY_TO_DOUBLE(NULLIF(TRIM(location_x), ''))        AS location_x,
    TRY_TO_NUMBER(NULLIF(TRIM(is_goal), ''))           AS is_goal,
    TRY_TO_DATE(NULLIF(TRIM(date_of_game), ''))        AS date_of_game,
    -- ... all 27 columns
FROM SHOTS_RAW;
```

**3. Parse lat/lng into separate columns**
```sql
UPDATE SHOTS_CLEAN
SET latitude  = TRY_TO_DOUBLE(TRIM(SPLIT_PART(lat_lng, ',', 1))),
    longitude = TRY_TO_DOUBLE(TRIM(SPLIT_PART(lat_lng, ',', 2)));
```

**4. Parse home/away string into structured columns**
```sql
UPDATE SHOTS_CLEAN
SET home_team = CASE
    WHEN home_away LIKE '%@%'   THEN TRIM(SPLIT_PART(home_away, '@', 2))
    WHEN home_away LIKE '%vs.%' THEN TRIM(SPLIT_PART(home_away, 'vs.', 1))
    END,
away_team = CASE
    WHEN home_away LIKE '%@%'   THEN TRIM(SPLIT_PART(home_away, '@', 1))
    WHEN home_away LIKE '%vs.%' THEN TRIM(SPLIT_PART(home_away, 'vs.', 2))
    END;
```

**5. Feature engineering** — see [Feature Engineering](#feature-engineering) section below.

---

### `04_analytics_view.sql` — Gold: Analytical Views

```sql
-- Main analytical view (known outcomes only)
CREATE OR REPLACE VIEW SHOTS_ANALYTICS AS
SELECT * FROM SHOTS_CLEAN
WHERE is_goal IS NOT NULL;

-- Isolated unknown-outcome records for audit
CREATE OR REPLACE VIEW ISOLATED_DATA AS
SELECT * FROM SHOTS_CLEAN
WHERE is_goal IS NULL;
```

Power BI connects to `SHOTS_ANALYTICS` as the primary data source.

---

## Feature Engineering

![Feature Engineering](assets/slides/slide-11.jpg)

All features added to `SHOTS_CLEAN` via `ALTER TABLE` + `UPDATE`:

| Feature | Source | Logic | Purpose |
|---|---|---|---|
| `total_seconds` | `remaining_min`, `remaining_sec` | `(min * 60) + sec` | Continuous time-remaining measure |
| `time_bucket` | `remaining_min` | 0-3 = Early / 4-7 = Mid / 7+ = Late | Match phase segmentation |
| `horizontal_zone` | `location_x` | x <= -67 = Left / x > 95 = Right / else = Center | Court horizontal region |
| `vertical_zone` | `location_y` | y <= 4 = Very Close / y <= 74 = Close / y <= 160 = Mid / else = Far | Shot range zone |
| `has_coordinates` | `location_x`, `location_y`, `lat`, `lng` | 'No' if x=0 and y=0, or lat/lng null | Flag for spatial analysis validity |

> Zone thresholds were derived using `PERCENTILE_CONT` analysis on the cleaned dataset — not arbitrary values.

---

## Data Modelling — Star Schema

Power BI was modelled using a **Star Schema** with one central Fact table and six Dimension tables. All relationships are One-to-Many from dimension to fact.

![Star Schema](assets/slides/slide-12.jpg)

```
              dim_shot_type
                   |
dim_season --- fact_shots --- dim_location
                   |
  dim_time --------+--------- dim_power
                   |
              dim_team
```

| Table | Type | Key Attributes |
|---|---|---|
| `fact_shots` | Fact | `is_goal`, `power_of_shot`, `distance_of_shot`, `location_x`, `location_y`, `total_seconds` |
| `dim_location` | Dimension | `area_of_shot`, `range_of_shot`, `horizontal_zone`, `vertical_zone` |
| `dim_shot_type` | Dimension | `type_of_shot`, `type_of_combined_shot` |
| `dim_season` | Dimension | `game_season` |
| `dim_time` | Dimension | `remaining_min`, `remaining_sec`, `time_bucket` |
| `dim_power` | Dimension | `power_of_shot`, power label |
| `dim_team` | Dimension | `team_name`, `home_team`, `away_team` |

---

## Presentation Walkthrough

The full presentation (`presentation.pptx`) is included in this repo.

<table>
  <tr>
    <td width="50%"><img src="assets/slides/slide-01.jpg" alt="Title Slide" width="100%"/><br/><sub><b>Project Introduction</b></sub></td>
    <td width="50%"><img src="assets/slides/slide-02.jpg" alt="Objectives" width="100%"/><br/><sub><b>Objectives</b></sub></td>
  </tr>
  <tr>
    <td><img src="assets/slides/slide-03.jpg" alt="Methodology" width="100%"/><br/><sub><b>Medallion Architecture Pipeline</b></sub></td>
    <td><img src="assets/slides/slide-04.jpg" alt="Dataset Profile" width="100%"/><br/><sub><b>Dataset Profile</b></sub></td>
  </tr>
  <tr>
    <td><img src="assets/slides/slide-05.jpg" alt="Data Quality" width="100%"/><br/><sub><b>Data Quality Assessment</b></sub></td>
    <td><img src="assets/slides/slide-06.jpg" alt="Duplicates" width="100%"/><br/><sub><b>Duplicate Columns Resolved</b></sub></td>
  </tr>
  <tr>
    <td><img src="assets/slides/slide-07.jpg" alt="Domain Understanding 1" width="100%"/><br/><sub><b>Domain Understanding — Coordinate System</b></sub></td>
    <td><img src="assets/slides/slide-08.jpg" alt="Domain Understanding 2" width="100%"/><br/><sub><b>Court Geometry Validation</b></sub></td>
  </tr>
  <tr>
    <td><img src="assets/slides/slide-09.jpg" alt="Deduplication" width="100%"/><br/><sub><b>Deduplication Logic</b></sub></td>
    <td><img src="assets/slides/slide-10.jpg" alt="Null Handling" width="100%"/><br/><sub><b>Null Handling Strategy</b></sub></td>
  </tr>
  <tr>
    <td><img src="assets/slides/slide-11.jpg" alt="Feature Engineering" width="100%"/><br/><sub><b>Feature Engineering</b></sub></td>
    <td><img src="assets/slides/slide-12.jpg" alt="Star Schema" width="100%"/><br/><sub><b>Star Schema Data Model</b></sub></td>
  </tr>
  <tr>
    <td><img src="assets/slides/slide-14.jpg" alt="Future Scope" width="100%"/><br/><sub><b>Limitations and Future Scope</b></sub></td>
    <td><img src="assets/slides/slide-15.jpg" alt="Q&A" width="100%"/><br/><sub><b>Q&A</b></sub></td>
  </tr>
</table>

---

## Tech Stack

| Layer | Tool |
|---|---|
| Cloud Data Platform | Snowflake |
| Pipeline Stages | Bronze / Silver / Gold (Medallion Architecture) |
| Transformation Language | Snowflake SQL |
| Data Modelling | Star Schema (Power BI) |
| Visualisation and BI | Microsoft Power BI |
| Source Data Format | CSV (27 columns, 30,697 rows) |
| Presentation | Microsoft PowerPoint |

---

## Future Enhancements

| Enhancement | Rationale |
|---|---|
| Player-level shot attribution | No player identifier in current dataset |
| Defensive context features | No data on opponent proximity at shot time |
| Movement-based spatial tracking | Static location; live positional tracking would improve zone analysis |
| Real-time streaming pipeline | Kafka or Azure Event Hubs for live dashboards instead of static batch |
| Shot outcome prediction model | ML layer using court position, power, time phase, and zone as features |

---

## Author

**Aniket Suryakant Ghadge**

Data Engineer with expertise in Azure, Snowflake, Databricks, PySpark, and Power BI. MSc in Data Analytics (First Class Honours), National College of Ireland.

[Portfolio](https://meetaniket.com) | [LinkedIn](https://linkedin.com/in/aniketghadge)
