CREATE OR REPLACE TABLE SHOTS_RAW (
    match_event_id STRING,
    location_x STRING,
    location_y STRING,
    remaining_min_1 STRING,
    power_of_shot_1 STRING,
    knockout_match_1 STRING,
    game_season STRING,
    remaining_sec_1 STRING,
    distance_of_shot_1 STRING,
    is_goal STRING,
    area_of_shot STRING,
    shot_basics STRING,
    range_of_shot STRING,
    team_name STRING,
    date_of_game STRING,
    home_away STRING,
    shot_id_number STRING,
    lat_lng STRING,
    type_of_shot STRING,
    type_of_combined_shot STRING,
    match_id STRING,
    team_id STRING,
    remaining_min_2 STRING,
    power_of_shot_2 STRING,
    knockout_match_2 STRING,
    remaining_sec_2 STRING,
    distance_of_shot_2 STRING
);

COPY INTO SHOTS_RAW
FROM @YDS_DB.RAW.YDS_STAGE
FILE_FORMAT = (
    TYPE = 'CSV'
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
)
ON_ERROR = 'CONTINUE';

-- Can be removed: Initial row count check
-- SELECT COUNT(*) FROM SHOTS_RAW;