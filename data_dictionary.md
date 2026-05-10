# Data Dictionary — Shot Performance Analytics

Covers the raw source dataset, cleaning decisions, engineered features, and the final analytical view.

---

## Raw Source — `yds_data.csv` (30,697 records, 27 columns)

All columns ingested as `STRING` into `SHOTS_RAW`. Duplicated columns were resolved before cleaning.

| Column | Type (Raw) | Notes |
|---|---|---|
| `match_event_id` | STRING | Unique identifier per shot event |
| `location_x` | STRING | Horizontal court position (-250 to 248) |
| `location_y` | STRING | Vertical court position — distance from basket |
| `remaining_min_1` | STRING | Valid: range 0-9 min. Retained and renamed to `remaining_min` |
| `remaining_min_2` | STRING | Invalid duplicate: range 0-99.6. Dropped |
| `remaining_sec_1` | STRING | Valid: range 0-9 sec. Retained and renamed to `remaining_sec` |
| `remaining_sec_2` | STRING | Invalid duplicate: range 0-99.8. Dropped |
| `power_of_shot_1` | STRING | Valid: scale 1-7. Retained and renamed to `power_of_shot` |
| `power_of_shot_2` | STRING | Invalid duplicate: range 1-99.6. Dropped |
| `distance_of_shot_1` | STRING | Valid: court range 20-94 ft. Retained and renamed to `distance_of_shot` |
| `distance_of_shot_2` | STRING | Invalid duplicate: range 9.4-114.7. Dropped |
| `knockout_match_1` | STRING | Valid: binary 0 or 1. Retained and renamed to `knockout_match` |
| `knockout_match_2` | STRING | Invalid duplicate: range 0-99.9. Dropped |
| `is_goal` | STRING | Shot outcome: 1 = scored, 0 = missed, null = unknown |
| `area_of_shot` | STRING | Court zone (e.g. Left Side(L), Mid Range, Paint Area) |
| `shot_basics` | STRING | Basic shot classification |
| `range_of_shot` | STRING | Distance bracket: Less than 8 ft / 8-16 ft / 16-24 ft / 24+ ft / Back Court |
| `team_name` | STRING | Team name |
| `type_of_shot` | STRING | Shot type (e.g. shot - 30, shot - 45) |
| `type_of_combined_shot` | STRING | Combined shot classification |
| `home_away` | STRING | Home/away context string (e.g. MANU @ POR, MANU vs. LIV) |
| `game_season` | STRING | Season identifier (e.g. 2000-01) |
| `date_of_game` | STRING | Game date as string (DD/MM/YYYY) — ~60% null |
| `shot_id_number` | STRING | Shot sequence number within match |
| `match_id` | STRING | Match identifier |
| `team_id` | STRING | Team identifier |
| `lat_lng` | STRING | Geographic coordinates as single comma-separated string |

---

## Silver Layer — `SHOTS_CLEAN`

Created in `03_cleaning_and_analysis.sql`. All types cast, all duplicates dropped, all features engineered.

### Type-cast Columns

| Column | Type | Cleaning Applied |
|---|---|---|
| `match_event_id` | NUMBER | `TRY_TO_NUMBER` + `NULLIF` on empty strings |
| `shot_id_number` | NUMBER | `TRY_TO_NUMBER` + `NULLIF` |
| `match_id` | NUMBER | `TRY_TO_NUMBER` + `NULLIF` |
| `team_id` | NUMBER | `TRY_TO_NUMBER` + `NULLIF` |
| `location_x` | DOUBLE | `TRY_TO_DOUBLE` + `NULLIF` |
| `location_y` | DOUBLE | `TRY_TO_DOUBLE` + `NULLIF` |
| `remaining_min` | NUMBER | `TRY_TO_NUMBER` + `NULLIF`, then cast to INTEGER |
| `remaining_sec` | NUMBER | `TRY_TO_NUMBER` + `NULLIF`, then cast to INTEGER |
| `power_of_shot` | NUMBER | `TRY_TO_NUMBER` + `NULLIF`, nulls set to -1 |
| `distance_of_shot` | DOUBLE | `TRY_TO_DOUBLE` + `NULLIF`, nulls set to -1 |
| `knockout_match` | NUMBER | `TRY_TO_NUMBER` + `NULLIF` |
| `is_goal` | NUMBER | `TRY_TO_NUMBER` + `NULLIF` |
| `date_of_game` | DATE | `TRY_TO_DATE` + `NULLIF` |

### Parsed Columns (added post-clean)

| Column | Source | Logic |
|---|---|---|
| `latitude` | `lat_lng` | `TRY_TO_DOUBLE(SPLIT_PART(lat_lng, ',', 1))` |
| `longitude` | `lat_lng` | `TRY_TO_DOUBLE(SPLIT_PART(lat_lng, ',', 2))` |
| `home_team` | `home_away` | Parsed from `@` (away format) or `vs.` (home format) |
| `away_team` | `home_away` | Parsed from `@` or `vs.` |

---

## Engineered Features

| Feature | Source | Logic | Purpose |
|---|---|---|---|
| `total_seconds` | `remaining_min`, `remaining_sec` | `(min * 60) + sec` (nulls coalesced to 0) | Continuous time measure |
| `time_bucket` | `remaining_min` | 0-3 = Early / 4-7 = Mid / 7+ = Late | Match phase segmentation |
| `horizontal_zone` | `location_x` | x <= -67 = Left / x > 95 = Right / else = Center | Court horizontal region |
| `vertical_zone` | `location_y` | y <= 4 = Very Close / y <= 74 = Close / y <= 160 = Mid / else = Far | Shot range zone |
| `has_coordinates` | `location_x`, `location_y`, `lat`, `lng` | 'No' if both x=0 and y=0, or lat/lng null | Flags records valid for spatial analysis |

> Zone thresholds (`horizontal_zone`, `vertical_zone`) were set using percentile analysis (`PERCENTILE_CONT`) on the cleaned data, not arbitrary boundaries.

---

## Gold Layer — `SHOTS_ANALYTICS` View

Created in `04_analytics_view.sql`.

| View | Filter Applied | Purpose |
|---|---|---|
| `SHOTS_ANALYTICS` | `WHERE is_goal IS NOT NULL` | Main analytical view — all records with known shot outcome |
| `ISOLATED_DATA` | `WHERE is_goal IS NULL` | Isolated unknown-outcome records for separate audit |

---

## Null Handling Summary

| Column | Null % | Decision |
|---|---|---|
| `DATE_OF_GAME` | ~60% | Retained — used only for context; not a join key |
| `TYPE_OF_COMBINED_SHOT` | ~50% | Retained as-is; excluded from shot-type KPIs |
| `TYPE_OF_SHOT` | ~49% | Retained as-is; excluded from shot-type KPIs |
| `IS_GOAL` | ~20% | Isolated into `ISOLATED_DATA` view; excluded from `SHOTS_ANALYTICS` |
| `GAME_SEASON` | ~19% | Retained |
| `LOCATION_X` / `LOCATION_Y` | ~5% | Flagged via `has_coordinates = 'No'` |
| `POWER_OF_SHOT` | Partial | Set to -1 (sentinel value for "unknown") |
| `DISTANCE_OF_SHOT` | Partial | Set to -1 (sentinel value for "unknown") |
