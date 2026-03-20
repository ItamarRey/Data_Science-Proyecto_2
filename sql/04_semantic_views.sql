/* ============================================================
   PROJECT: Anime Analysis - 04_semantic_views.sql
   Capa semántica para facilitar el análisis
   ============================================================ */

USE anime_project_sql;

-- 1. VISTA ENRIQUECIDA
CREATE OR REPLACE VIEW vw_anime_scores_enriched AS
SELECT
    f.fact_id,
    f.username,
    du.gender,
    du.location,
    da.title AS jp_title,
    da.title_english AS en_title,
    da.type AS anime_type,
    da.aired,
    da.studio,
    da.genre,
    f.user_score,
    f.user_status
FROM fct_user_scores f
JOIN dim_anime da ON f.anime_id = da.anime_id
JOIN dim_users du ON f.username = du.username;

-- 2. VISTA DE ANÁLISIS: Rendimiento por Anime (KPIs de contenido)
CREATE OR REPLACE VIEW vw_anime_performance_kpi AS
SELECT
    jp_title,
    en_title,
    anime_type,
    studio,
    COUNT(*) AS total_ratings,
    ROUND(AVG(user_score), 2) AS avg_user_score,
    SUM(CASE WHEN user_status = 'Completed' THEN 1 ELSE 0 END) AS total_completed
FROM vw_anime_scores_enriched
GROUP BY jp_title, en_title, anime_type, studio;

-- 3. VISTA DE ANÁLISIS: Preferencias por Género (KPIs demográficos)
CREATE OR REPLACE VIEW vw_genre_demographics_kpi AS
SELECT
    SUBSTRING_INDEX(genre, ',', 1) AS main_genre,
    gender,
    COUNT(*) AS n_ratings,
    ROUND(AVG(user_score), 2) AS avg_score
FROM vw_anime_scores_enriched
WHERE gender IN ('Male', 'Female') 
  AND genre IS NOT NULL
GROUP BY main_genre, gender;

-- VALIDACIÓN 1: Chequeo de Integridad
SELECT 
    COUNT(*) AS total_view_rows,
    COUNT(DISTINCT jp_title) AS unique_animes,
    COUNT(DISTINCT username) AS unique_users
FROM vw_anime_scores_enriched;

-- VALIDACIÓN 2: Chequeo de Lógica de Contenido (Top 10 Animes)
SELECT 
    jp_title,
    en_title,
    total_ratings,
    avg_user_score,
    total_completed
FROM vw_anime_performance_kpi 
WHERE total_ratings > 100  
ORDER BY avg_user_score DESC 
LIMIT 10;

-- VALIDACIÓN 3: Chequeo Demográfico (Métricas por Género)
SELECT 
    gender, 
    COUNT(DISTINCT studio) AS studios_evaluated,
    SUM(n_ratings) AS total_votes,
    ROUND(AVG(avg_score), 2) AS global_avg_score
FROM vw_studio_demographics_kpi
GROUP BY gender;