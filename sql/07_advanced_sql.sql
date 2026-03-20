/* ============================================================
   PROJECT TEMPLATE - 08_advanced_sql.sql
   SQL avanzado
   ============================================================ */

USE anime_project_sql;

/* ---------- Function ---------- */

DELIMITER $$

DROP FUNCTION IF EXISTS fn_get_anime_status$$
CREATE FUNCTION fn_get_anime_status(p_stddev DECIMAL(10,2))
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    DECLARE v_status VARCHAR(20);
    IF p_stddev IS NULL THEN 
        SET v_status = 'No Data';
    ELSEIF p_stddev < 1.2 THEN 
        SET v_status = 'Consensus';
    ELSEIF p_stddev BETWEEN 1.2 AND 1.8 THEN 
        SET v_status = 'Neutral';
    ELSE 
        SET v_status = 'Controversial';
    END IF;
    RETURN v_status;
END$$

DELIMITER ;

/* ---------- Procedure ---------- */

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_refresh_anime_stats$$
CREATE PROCEDURE sp_refresh_anime_stats(IN p_min_votes INT)
BEGIN
    DECLARE v_processed_rows BIGINT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error en sp_refresh_anime_stats: Transaccion cancelada';
    END;

    START TRANSACTION;

    UPDATE dim_anime 
    SET studio = SUBSTRING_INDEX(studio, ',', 1),
        genre = SUBSTRING_INDEX(genre, ',', 1)
    WHERE studio LIKE '%,%' OR genre LIKE '%,%';

    SET v_processed_rows = (
        SELECT COUNT(*) 
        FROM fct_user_scores 
        WHERE user_score >= 1
    );

    COMMIT;

    SELECT 
        v_processed_rows AS total_valid_scores,
        p_min_votes AS filter_threshold_applied;
END$$

DELIMITER ;

/* ---------- Trigger ---------- */

DELIMITER $$

DROP TRIGGER IF EXISTS trg_validate_score$$
CREATE TRIGGER trg_validate_score
BEFORE INSERT ON fct_user_scores
FOR EACH ROW
BEGIN
    IF NEW.user_score < 1 OR NEW.user_score > 10 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: user_score debe estar entre 1 y 10';
    END IF;
    
    SET NEW.ingested_at = CURRENT_TIMESTAMP;
END$$

DELIMITER ;

/* ---------- Smoke Tests ---------- */

SELECT 
    da.title_english, 
    fn_get_anime_status(ROUND(STDDEV(f.user_score), 2)) AS status_label
FROM fct_user_scores f
JOIN dim_anime da ON f.anime_id = da.anime_id
GROUP BY da.title_english
LIMIT 5;

CALL sp_refresh_anime_stats(50);