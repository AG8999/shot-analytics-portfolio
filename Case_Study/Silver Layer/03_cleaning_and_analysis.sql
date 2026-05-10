-- Duplicate Column Investigation
-- Analysis Query - Can be removed after validation
-- SELECT COUNT(*) 
-- FROM SHOTS_RAW
-- WHERE remaining_min_1 != remaining_min_2;

-- SELECT COUNT(*) 
-- FROM SHOTS_RAW
-- WHERE power_of_shot_1 != power_of_shot_2;

-- SELECT COUNT(*) 
-- FROM SHOTS_RAW
-- WHERE knockout_match_1 != knockout_match_2;



-- Drop Duplicate Columns
-- Eliminating or Droping Duplicate remaining_min_1 colums
-- SELECT
--     COUNT_IF(remaining_min_1 IS NULL),
--     COUNT_IF(remaining_min_2 IS NULL)
-- FROM SHOTS_RAW;

-- SELECT 
--     MIN(remaining_min_1), MAX(remaining_min_1),
--     MIN(remaining_min_2), MAX(remaining_min_2)
-- FROM SHOTS_RAW;

-- SELECT 
--     remaining_min_1,
--     remaining_sec_1,
--     remaining_min_2,
--     remaining_sec_2
-- FROM SHOTS_RAW
-- LIMIT 20;

-- -- Eliminating or Droping Duplicate remaining_min_1 colums
-- SELECT
--     COUNT_IF(remaining_sec_1 IS NULL),
--     COUNT_IF(remaining_sec_2 IS NULL)
-- FROM SHOTS_RAW;

-- SELECT 
--     MIN(remaining_sec_1), MAX(remaining_sec_1),
--     MIN(remaining_sec_2), MAX(remaining_sec_2)
-- FROM SHOTS_RAW;

-- SELECT 
--     MIN(knockout_match_1), MAX(knockout_match_1),
--         MIN(knockout_match_2), MAX(knockout_match_2)
-- FROM SHOTS_RAW;

--  DROPPING AFTER VERIFYING:
ALTER TABLE SHOTS_RAW
DROP COLUMN 
    remaining_min_2,
    remaining_sec_2,
    power_of_shot_2,
    distance_of_shot_2,
    knockout_match_2;


ALTER TABLE SHOTS_RAW RENAME COLUMN remaining_min_1 TO remaining_min;
ALTER TABLE SHOTS_RAW RENAME COLUMN remaining_sec_1 TO remaining_sec;
ALTER TABLE SHOTS_RAW RENAME COLUMN power_of_shot_1 TO power_of_shot;
ALTER TABLE SHOTS_RAW RENAME COLUMN distance_of_shot_1 TO distance_of_shot;
ALTER TABLE SHOTS_RAW RENAME COLUMN knockout_match_1 TO knockout_match;

ALTER TABLE SHOTS_RAW
ALTER COLUMN remaining_min SET DATA TYPE INTEGER;

ALTER TABLE SHOTS_RAW
ALTER COLUMN remaining_sec SET DATA TYPE INTEGER;

CREATE OR REPLACE TABLE SHOTS_CLEAN AS
SELECT

    -- IDs
    TRY_TO_NUMBER(NULLIF(TRIM(match_event_id), ''))        AS match_event_id,
    TRY_TO_NUMBER(NULLIF(TRIM(shot_id_number), ''))        AS shot_id_number,
    TRY_TO_NUMBER(NULLIF(TRIM(match_id), ''))              AS match_id,
    TRY_TO_NUMBER(NULLIF(TRIM(team_id), ''))               AS team_id,

    -- Location
    TRY_TO_DOUBLE(NULLIF(TRIM(location_x), ''))            AS location_x,
    TRY_TO_DOUBLE(NULLIF(TRIM(location_y), ''))            AS location_y,
    TRIM(lat_lng)                                          AS lat_lng,

    -- Time
    TRY_TO_NUMBER(NULLIF(TRIM(remaining_min), ''))         AS remaining_min,
    TRY_TO_NUMBER(NULLIF(TRIM(remaining_sec), ''))         AS remaining_sec,

    -- Shot Attributes
    TRY_TO_NUMBER(NULLIF(TRIM(power_of_shot), ''))         AS power_of_shot,
    TRY_TO_DOUBLE(NULLIF(TRIM(distance_of_shot), ''))      AS distance_of_shot,
    TRY_TO_NUMBER(NULLIF(TRIM(knockout_match), ''))        AS knockout_match,
    TRY_TO_NUMBER(NULLIF(TRIM(is_goal), ''))               AS is_goal,

    -- Categorical Columns
    TRIM(area_of_shot)                                     AS area_of_shot,
    TRIM(shot_basics)                                      AS shot_basics,
    TRIM(range_of_shot)                                    AS range_of_shot,
    TRIM(team_name)                                        AS team_name,
    TRIM(type_of_shot)                                     AS type_of_shot,
    TRIM(type_of_combined_shot)                             AS type_of_combined_shot,
    TRIM(home_away)                                        AS home_away,
    TRIM(game_season)                                      AS game_season,

    -- Date
    TRY_TO_DATE(NULLIF(TRIM(date_of_game), ''))            AS date_of_game

FROM SHOTS_RAW;


-- SELECT COUNT(*) FROM SHOTS_CLEAN;

-- LAT / LONG Split

ALTER TABLE SHOTS_CLEAN
ADD COLUMN latitude FLOAT;

ALTER TABLE SHOTS_CLEAN
ADD COLUMN longitude FLOAT;

UPDATE SHOTS_CLEAN
SET 
latitude = TRY_TO_DOUBLE(TRIM(SPLIT_PART(lat_lng, ',', 1))),
longitude = TRY_TO_DOUBLE(TRIM(SPLIT_PART(lat_lng, ',', 2)));

-- Home / Away Split

ALTER TABLE SHOTS_CLEAN
ADD (
home_team STRING,
away_team STRING,
is_home STRING
);

UPDATE SHOTS_CLEAN
SET
home_team = CASE
WHEN Home_away LIKE '%@%' THEN TRIM(SPLIT_PART(Home_away, '@', 2))
WHEN Home_away LIKE '%vs.%' THEN TRIM(SPLIT_PART(Home_away, 'vs.', 1))
END,

away_team = CASE
WHEN Home_away LIKE '%@%' THEN TRIM(SPLIT_PART(Home_away, '@', 1))
WHEN Home_away LIKE '%vs.%' THEN TRIM(SPLIT_PART(Home_away, 'vs.', 2))
END;


-- Feature Engineering

ALTER TABLE SHOTS_CLEAN
ADD COLUMN total_seconds NUMBER;

UPDATE SHOTS_CLEAN
SET total_seconds = COALESCE(remaining_min,0)*60 + COALESCE(remaining_sec,0);

ALTER TABLE SHOTS_CLEAN
ADD COLUMN time_bucket STRING;YDS_DB.RAW

UPDATE SHOTS_CLEAN
SET time_bucket =
CASE
WHEN remaining_min BETWEEN 0 AND 3 THEN 'Early'
WHEN remaining_min BETWEEN 4 AND 7 THEN 'Mid'
ELSE 'Late'
END;


-- Zone Creation
ALTER TABLE SHOTS_CLEAN
ADD COLUMN horizontal_zone STRING;


-- SELECT 
--     MIN(location_x), MAX(location_x),
--     MIN(location_y), MAX(location_y)
-- FROM SHOTS_CLEAN;

-- SELECT COUNT(*)
-- FROM SHOTS_CLEAN
-- WHERE location_y < 0;

-- SELECT 
--     MIN(location_y), 
--     PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY location_y) as pert_25,
--     PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY location_y) as pert_50,
--     PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY location_y) as pert_75,
--     MAX(location_y)
-- FROM SHOTS_ANALYTICS;

-- SELECT 
--     MIN(location_x), 
--     PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY location_x) as pert_25,
--     PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY location_x) as pert_50,
--     PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY location_x) as pert_75,
--     MAX(location_x)
-- FROM SHOTS_ANALYTICS;

UPDATE SHOTS_CLEAN
SET horizontal_zone =
CASE
WHEN location_x <= -67 THEN 'Left'
WHEN location_x > 95 THEN 'Right'
ELSE 'Center'
END;

ALTER TABLE SHOTS_CLEAN
ADD COLUMN vertical_zone STRING;

ALTER TABLE SHOTS_CLEAN
ADD COLUMN has_coordinates STRING;

UPDATE SHOTS_CLEAN
SET vertical_zone =
CASE
WHEN location_y <= 4 THEN 'Very Close'
WHEN location_y <= 74 THEN 'Close'
WHEN location_y <= 160 THEN 'Mid'
ELSE 'Far'
END;

UPDATE SHOTS_CLEAN
SET has_coordinates =
CASE
WHEN location_x = 0 AND location_y = 0 THEN 'No'
WHEN latitude IS NULL OR longitude IS NULL THEN 'No'
ELSE 'Yes'
END;

UPDATE SHOTS_CLEAN
SET POWER_OF_SHOT = COALESCE(POWER_OF_SHOT, -1);

UPDATE SHOTS_CLEAN
SET DISTANCE_OF_SHOT = COALESCE(DISTANCE_OF_SHOT, -1);



