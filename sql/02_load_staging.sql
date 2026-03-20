/* ============================================================
   ANIME PROJECT - 02_load_staging.sql
   Valida la carga de los CSV a las tablas stg_*_raw
   ============================================================ */

USE anime_project_sql;

/* ---------- 1. Checks de volumen ---------- */
SELECT 'stg_anime_raw' AS table_name, COUNT(*) AS n_rows FROM stg_anime_raw
UNION ALL
SELECT 'stg_users_raw' AS table_name, COUNT(*) AS n_rows FROM stg_users_raw
UNION ALL
SELECT 'stg_user_anime_raw' AS table_name, COUNT(*) AS n_rows FROM stg_user_anime_raw;

/* ---------- 2. Muestras (Inspección visual) ---------- */
SELECT * FROM stg_anime_raw LIMIT 10;
SELECT * FROM stg_users_raw LIMIT 10;
SELECT * FROM stg_user_anime_raw LIMIT 50 OFFSET 100;

/* ---------- 3. Checks de parseabilidad (Calidad inicial) ---------- */

SELECT 
    COUNT(*) AS total_rows,
    SUM(CASE WHEN anime_id NOT REGEXP '^[0-9]+$' THEN 1 ELSE 0 END) AS invalid_anime_id_count,
    SUM(CASE WHEN score = 'Unknown' THEN 1 ELSE 0 END) AS unknown_score_count,
    SUM(CASE WHEN title IS NULL OR title = '' THEN 1 ELSE 0 END) AS empty_title_count,
    SUM(CASE WHEN `type` IS NULL OR `type` = '' THEN 1 ELSE 0 END) AS empty_type_count
FROM stg_anime_raw;

SELECT 
    COUNT(*) AS total_users,
    SUM(CASE WHEN user_id NOT REGEXP '^[0-9]+$' THEN 1 ELSE 0 END) AS invalid_user_id_count,
    SUM(CASE WHEN username IS NULL OR username = '' THEN 1 ELSE 0 END) AS empty_username_count,
    SUM(CASE WHEN gender NOT IN ('Male', 'Female', 'Non-Binary') AND gender <> '' THEN 1 ELSE 0 END) AS non_standard_gender_count
FROM stg_users_raw;

SELECT 
    COUNT(*) AS total_records,
    SUM(CASE WHEN my_score = '0' THEN 1 ELSE 0 END) AS zero_score_count,
    SUM(CASE WHEN my_status NOT IN ('1','2','3','4','6') THEN 1 ELSE 0 END) AS invalid_status_code_count,
    SUM(CASE WHEN username IS NULL OR username = '' THEN 1 ELSE 0 END) AS orphaned_records_count
FROM stg_user_anime_raw;

/* ---------- 4. Check específico de fechas en Usuarios ---------- */
SELECT 
    COUNT(*) AS total_users,
    SUM(CASE WHEN birth_date = '0000-00-00' THEN 1 ELSE 0 END) AS zero_date_count,
    SUM(CASE WHEN birth_date IS NULL OR birth_date = '' THEN 1 ELSE 0 END) AS empty_date_count,
    SUM(CASE WHEN birth_date REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' 
             AND birth_date <> '0000-00-00' THEN 1 ELSE 0 END) AS valid_looking_dates,
    SUM(CASE WHEN birth_date NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' 
             AND birth_date <> '' 
             AND birth_date IS NOT NULL THEN 1 ELSE 0 END) AS malformed_dates
FROM stg_users_raw;