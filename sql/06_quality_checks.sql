/* ============================================================
   PROYECTO: Anime Analysis - Data Quality Checks
   ============================================================ */

USE student_project_sql;

-- 1) COMPROBACIÓN DE NULOS CRÍTICOS
-- Validamos que las claves de conexión y la métrica principal no tengan huecos.
SELECT 
    SUM(CASE WHEN username IS NULL OR username = '' THEN 1 ELSE 0 END) AS null_usernames,
    SUM(CASE WHEN anime_id IS NULL THEN 1 ELSE 0 END) AS null_animes,
    SUM(CASE WHEN user_score IS NULL THEN 1 ELSE 0 END) AS null_scores
FROM fct_user_scores;


-- 2) INTEGRIDAD REFERENCIAL (Huérfanos)
-- ¿Hay notas vinculadas a un username que NO existe en dim_users?
SELECT COUNT(*) AS orphan_users
FROM fct_user_scores f
LEFT JOIN dim_users du ON f.username = du.username
WHERE du.username IS NULL;

-- ¿Hay notas vinculadas a un anime_id que NO existe en dim_anime?
SELECT COUNT(*) AS orphan_animes
FROM fct_user_scores f
LEFT JOIN dim_anime da ON f.anime_id = da.anime_id
WHERE da.anime_id IS NULL;


-- 3) DUPLICADOS DE NEGOCIO
-- Un usuario no debería tener más de una nota para el mismo anime.
SELECT 
    username, 
    anime_id, 
    COUNT(*) AS n_dups
FROM fct_user_scores
GROUP BY username, anime_id
HAVING n_dups > 1
ORDER BY n_dups DESC;


-- 4) VALIDACIÓN DE RANGOS Y COHERENCIA
-- Comprobamos que las notas estén en el rango oficial (0-10).
SELECT 
    'Notas fuera de rango' AS check_label, 
    COUNT(*) AS total_issues
FROM fct_user_scores
WHERE user_score < 0 OR user_score > 10;
SELECT 
    MIN(join_date) AS fecha_mas_antigua,
    MAX(join_date) AS fecha_mas_reciente
FROM dim_users;


-- 5) CALIDAD DE LA DIMENSIÓN ANIME (Proporción de error)
SELECT 
    COUNT(*) AS total_animes,
    SUM(CASE WHEN aired IS NULL OR aired = '' OR aired NOT LIKE "%'from': '%" THEN 1 ELSE 0 END) AS animes_without_date,
    ROUND(SUM(CASE WHEN aired IS NULL OR aired = '' OR aired NOT LIKE "%'from': '%" THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS wrong_date_pct
FROM dim_anime;
