/* ============================================================
   PROYECTO: Anime Analysis - 05_analysis_queries.sql
   Preguntas de negocio y análisis avanzado
   ============================================================ */

USE anime_project_sql;

-- Q1: Evolución de registros de usuarios por año
-- Objetivo: Medir el crecimiento de la base de usuarios de la plataforma.
SELECT 
    YEAR(join_date) AS join_year, 
    COUNT(*) AS new_users_count
FROM dim_users
WHERE join_date IS NOT NULL
GROUP BY join_year
ORDER BY join_year ASC;


-- Q2: Top 3 Animes por cada Tipo (TV, Movie, OVA)
-- Objetivo: Identificar los líderes de mercado por formato.
WITH ranked_types AS (
    SELECT 
        en_title, 
        jp_title,
        anime_type, 
        avg_user_score,
        ROW_NUMBER() OVER(PARTITION BY anime_type ORDER BY avg_user_score DESC) as top_by_type
    FROM vw_anime_performance_kpi
    WHERE total_ratings > 50
)
SELECT * FROM ranked_types WHERE top_by_type <= 3;


-- Q3: Estudios con mayor volumen de actividad
-- Objetivo: Determinar qué estudios dominan la cuota de mercado.
SELECT 
    studio, 
    SUM(total_ratings) AS total_reviews,
    COUNT(DISTINCT jp_title) AS total_animes_produced
FROM vw_anime_performance_kpi
GROUP BY studio
ORDER BY total_reviews DESC
LIMIT 10;


-- Q4: Tasa de Finalización (Completion Rate) por Anime
-- Objetivo: ¿Qué porcentaje de usuarios terminan el contenido?
SELECT 
    en_title, 
    anime_type,
    total_ratings, 
    total_completed,
    ROUND((total_completed / total_ratings) * 100, 2) AS completion_rate_pct
FROM vw_anime_performance_kpi
WHERE total_ratings > 100
ORDER BY total_ratings desc, completion_rate_pct DESC
LIMIT 10;


-- Q5: Brecha de género por anime
-- Objetivo: Identificar animes con preferencias demográficas marcadas.
WITH gender_pivot AS (
    SELECT 
        main_genre,
        MAX(CASE WHEN gender = 'Male' THEN avg_score END) AS male_avg,
        MAX(CASE WHEN gender = 'Male' THEN n_ratings END) AS male_votes,
        MAX(CASE WHEN gender = 'Female' THEN avg_score END) AS female_avg,
        MAX(CASE WHEN gender = 'Female' THEN n_ratings END) AS female_votes
    FROM vw_genre_demographics_kpi
    GROUP BY main_genre
)
SELECT 
    main_genre, 
    male_avg, 
    male_votes,
    female_avg, 
    female_votes,
    ABS(male_avg - female_avg) AS score_gap
FROM gender_pivot
WHERE male_votes > 50 AND female_votes > 50
ORDER BY score_gap DESC
LIMIT 15;

-- Q6: La "Época Dorada" del Anime
-- Objetivo: Identificar los años en los que la media de notas de anime es más alta.
WITH cleaned_dates AS (
    SELECT 
        LEFT(SUBSTRING_INDEX(SUBSTRING_INDEX(aired, "'from': '", -1), "'", 1), 4) AS release_year,
        user_score
    FROM vw_anime_scores_enriched
    WHERE aired LIKE "%'from': '%" 
      AND aired NOT LIKE "%'from': None%"
)
SELECT 
    release_year, 
    COUNT(*) AS total_animes_rated,
    ROUND(AVG(user_score), 2) AS avg_year_score
FROM cleaned_dates
WHERE release_year REGEXP '^[0-9]{4}$' 
GROUP BY release_year
HAVING total_animes_rated > 10
ORDER BY avg_year_score  desc
limit 10;


-- Q7: Análisis de Animes "Controversiales" (Polarización)
-- Objetivo: Encontrar animes con opiniones muy divididas.
SELECT 
    da.title_english AS en_title, 
    da.title as jp_title,
    COUNT(f.user_score) AS ratings,
    ROUND(STDDEV(f.user_score), 2) AS score_stddev
FROM fct_user_scores f
JOIN dim_anime da ON f.anime_id = da.anime_id
GROUP BY da.title_english, jp_title
HAVING ratings > 100
ORDER BY score_stddev DESC
LIMIT 10;


-- Q8: Rigurosidad de puntuación por género
-- Objetivo: Comparar el comportamiento de voto entre géneros.
SELECT 
    gender, 
    ROUND(AVG(user_score), 2) AS global_avg_score,
    COUNT(*) AS total_votes
FROM vw_anime_scores_enriched
WHERE gender IN ('Male', 'Female', 'Non-Binary')
GROUP BY gender;


-- Q9: Ranking de Géneros de Anime más consumidos
-- Objetivo: Identificar los géneros más populares en volumen.
SELECT 
    SUBSTRING_INDEX(genre, ',', 1) AS main_genre, 
    COUNT(*) AS whatched_by_users
FROM vw_anime_scores_enriched
GROUP BY main_genre
ORDER BY whatched_by_users DESC
LIMIT 10;


-- Q10: Cuota de Mercado de los Top 5 Estudios (Market Share)
-- Objetivo: Relevancia de los grandes estudios sobre el total.
WITH total_rev AS (
    SELECT COUNT(*) AS total FROM fct_user_scores
)
SELECT 
    studio, 
    COUNT(*) AS total_reviews,
    COUNT(DISTINCT jp_title) AS catalog_size,
    ROUND((COUNT(*) / (SELECT total FROM total_rev)) * 100, 2) AS market_share_pct
FROM vw_anime_scores_enriched
GROUP BY studio
ORDER BY total_reviews DESC
LIMIT 5;


-- Q11: Eficiencia de los Estudios (Calidad vs Cantidad)
-- Objetivo: Estudios con pocos títulos pero excelente valoración.
SELECT 
    SUBSTRING_INDEX(studio, ',', 1) AS primary_studio,
    COUNT(DISTINCT jp_title) AS animes_count,
    ROUND(AVG(user_score), 2) AS avg_quality_score
FROM vw_anime_scores_enriched
WHERE studio IS NOT NULL AND studio != ''
GROUP BY primary_studio
HAVING animes_count BETWEEN 2 AND 10
ORDER BY avg_quality_score DESC
LIMIT 10;


-- Q12 Evolucionada: Índice de Fidelidad por Formato
-- Objetivo: Ver qué formatos generan más satisfacción en quienes llegan al final vs abandonan.
SELECT 
    anime_type, 
    COUNT(*) AS total_interactions,
    ROUND(AVG(CASE WHEN user_status = 'Completed' THEN user_score END), 2) AS avg_score_completed,
    ROUND(AVG(CASE WHEN user_status = 'Dropped' THEN user_score END), 2) AS avg_score_dropped,
    ROUND(
        AVG(CASE WHEN user_status = 'Completed' THEN user_score END) - 
        AVG(CASE WHEN user_status = 'Dropped' THEN user_score END), 2
    ) AS loyalty_gap
FROM vw_anime_scores_enriched
WHERE user_status IN ('Completed', 'Dropped')
GROUP BY anime_type
HAVING total_interactions > 100
ORDER BY loyalty_gap DESC;