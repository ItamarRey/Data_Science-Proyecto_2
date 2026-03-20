/* ============================================================
   ANIME PROJECT - 03_transform_core.sql
   Cleaning + Core Load de la capa Staging
   ============================================================ */

USE anime_project_sql;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE fct_user_scores;
TRUNCATE TABLE dim_anime;
TRUNCATE TABLE dim_users;
SET FOREIGN_KEY_CHECKS = 1;

/* ---------- Dimension: Anime ---------- */
INSERT INTO dim_anime (anime_id, title, title_english, type, source, aired, episodes, status, airing, rating, score_avg, studio, genre)
SELECT DISTINCT
    CAST(TRIM(anime_id) AS UNSIGNED) AS anime_id,
    TRIM(title) AS title,
    TRIM(title_english) AS title_english,
    TRIM(type) AS type,
    TRIM(source) AS source,
    TRIM(aired) AS aired,
    NULLIF(TRIM(episodes), 'Unknown') AS episodes,
    TRIM(status) AS status,
    CASE WHEN TRIM(airing) = 'True' THEN 1 ELSE 0 END AS airing,
    TRIM(rating) AS rating,
    CAST(NULLIF(TRIM(score), 'Unknown') AS DECIMAL(4,2)) AS score_avg,
    TRIM(studio) AS studio,
    TRIM(genre) AS genre
FROM stg_anime_raw
WHERE TRIM(anime_id) REGEXP '^[0-9]+$';

/* ---------- Dimension: Users ---------- */
INSERT INTO dim_users (user_id, username, gender, location, join_date, birth_date, user_completed)
SELECT 
    CAST(TRIM(user_id) AS UNSIGNED) AS user_id,
    MIN(TRIM(username)) AS username,
    MIN(TRIM(gender)) AS gender,
    MIN(TRIM(location)) AS location,
    MIN(STR_TO_DATE(NULLIF(TRIM(join_date), ''), '%Y-%m-%d')) AS join_date,
    CASE 
        WHEN TRIM(MIN(birth_date)) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN CAST(TRIM(MIN(birth_date)) AS DATE)
        ELSE NULL 
    END AS birth_date,
    MAX(CAST(TRIM(user_completed) AS UNSIGNED)) AS user_completed
FROM stg_users_raw
WHERE TRIM(user_id) REGEXP '^[0-9]+$'
  AND username IS NOT NULL
GROUP BY CAST(TRIM(user_id) AS UNSIGNED);

/* ---------- Fact: User Scores ---------- */
INSERT INTO fct_user_scores (username, anime_id, user_score, user_status)
select DISTINCT
    TRIM(e.username) AS username,
    CAST(TRIM(e.anime_id) AS UNSIGNED) AS anime_id,
    CAST(TRIM(e.my_score) AS UNSIGNED) AS user_score,
    CASE 
        WHEN TRIM(e.my_status) = '1' THEN 'Watching'
        WHEN TRIM(e.my_status) = '2' THEN 'Completed'
        WHEN TRIM(e.my_status) = '3' THEN 'On Hold'
        WHEN TRIM(e.my_status) = '4' THEN 'Dropped'
        WHEN TRIM(e.my_status) = '6' THEN 'Plan to Watch'
        ELSE 'Unknown'
    END AS user_status
FROM stg_user_anime_raw e
JOIN dim_users du ON du.username = TRIM(e.username)
JOIN dim_anime da ON da.anime_id = CAST(TRIM(e.anime_id) AS UNSIGNED)
WHERE TRIM(e.my_score) REGEXP '^[0-9]+$'
  AND TRIM(e.my_score) <> '0';
SELECT COUNT(*) AS n_facts FROM fct_user_scores;

/* ---------- Check de volumen ---------- */
SELECT 'dim_anime' AS table_name, COUNT(*) AS n_rows FROM dim_anime
UNION ALL
SELECT 'dim_users' AS table_name, COUNT(*) AS n_rows FROM dim_users
UNION ALL
SELECT 'fct_user_scores' AS table_name, COUNT(*) AS n_rows FROM fct_user_scores;
