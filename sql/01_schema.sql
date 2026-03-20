/* ============================================================
   ANIME PROJECT - 01_schema.sql
   Basado en MyAnimeList Dataset
   ============================================================ */

CREATE DATABASE IF NOT EXISTS anime_project_sql;
USE anime_project_sql;

/* ---------- Staging (raw, todo texto) ---------- */
DROP TABLE IF EXISTS stg_user_anime_raw;
DROP TABLE IF EXISTS stg_anime_raw;
DROP TABLE IF EXISTS stg_users_raw;

CREATE TABLE stg_anime_raw (
    anime_id TEXT,
    title VARCHAR(500),
    title_english VARCHAR(500),
    title_japanese VARCHAR(500),
    title_synonyms TEXT,          
    image_url VARCHAR(500),
    `type` VARCHAR(100),
    source VARCHAR(100),
    episodes VARCHAR(100),
    status VARCHAR(100),
    airing VARCHAR(100),
    aired_string VARCHAR(255),
    aired VARCHAR(255),
    duration VARCHAR(100),
    rating VARCHAR(100),
    score VARCHAR(100),
    scored_by VARCHAR(100),
    `rank` VARCHAR(100),
    popularity VARCHAR(100),
    members VARCHAR(100),
    favorites VARCHAR(100),
    background TEXT,             
    premiered VARCHAR(100),
    broadcast VARCHAR(100),
    related TEXT,                
    producer TEXT,               
    licensor TEXT,               
    studio VARCHAR(255),
    genre TEXT,                  
    opening_theme TEXT,          
    ending_theme TEXT,           
    source_file VARCHAR(120) DEFAULT 'AnimeList.csv',
    ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_users_raw (
    username TEXT,
    user_id VARCHAR(100),
    user_watching VARCHAR(100),
    user_completed VARCHAR(100),
    user_onhold VARCHAR(100),
    user_dropped VARCHAR(100),
    user_plantowatch VARCHAR(100),
    user_days_spent_watching VARCHAR(100),
    gender VARCHAR(100),
    location VARCHAR(255),
    birth_date VARCHAR(100),
    access_rank VARCHAR(100),
    join_date VARCHAR(100),
    last_online VARCHAR(100),
    stats_mean_score VARCHAR(100),
    stats_rewatched VARCHAR(100),
    stats_episodes VARCHAR(100),
    source_file VARCHAR(120) DEFAULT 'UserList.csv',
    ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_user_anime_raw (
    username TEXT,
    anime_id VARCHAR(100),
    my_watched_episodes VARCHAR(100),
    my_start_date VARCHAR(100),
    my_finish_date VARCHAR(100), 
    my_score VARCHAR(100), 
    my_status VARCHAR(100),
    my_rewatching VARCHAR(100),
    my_rewatching_ep VARCHAR(100),
    my_last_updated VARCHAR(100),
    my_tags TEXT,
    source_file VARCHAR(120) DEFAULT 'UserAnimeList.csv',
    ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

/* ---------- Core (clean) ---------- */
DROP TABLE IF EXISTS fct_user_scores;
DROP TABLE IF EXISTS dim_users;
DROP TABLE IF EXISTS dim_anime;

CREATE TABLE dim_anime (
    anime_id INT PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    title_english VARCHAR(255),
    type VARCHAR(100),
    source VARCHAR(100),
    episodes INT NULL,
    status VARCHAR(100),
    airing BOOLEAN,
    aired VARCHAR(100),
    rating VARCHAR(100),
    score_avg DECIMAL(4,2),
    studio VARCHAR(255),
    genre TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE dim_users (
    user_id INT PRIMARY KEY,
    username VARCHAR(150) NOT NULL UNIQUE,
    gender VARCHAR(100),
    location VARCHAR(255),
    join_date DATE NULL,
    birth_date DATE NULL,
    user_completed INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE fct_user_scores (
    fact_id BIGINT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(150) NOT NULL,
    anime_id INT NOT NULL,
    user_score INT NOT NULL,
    user_status VARCHAR(100),
    ingested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_scores_anime FOREIGN KEY (anime_id) REFERENCES dim_anime(anime_id),
    CONSTRAINT fk_scores_users FOREIGN KEY (username) REFERENCES dim_users(username)
);
