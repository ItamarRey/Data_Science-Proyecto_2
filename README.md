# Anime Community & Ratings Analysis (2018 Dataset)

## 1. Resumen del Proyecto
Este proyecto transforma un dataset bruto de MyAnimeList (2018) en un pipeline de datos completo, profesional y reproducible en **MySQL**.

El objetivo es demostrar un flujo de trabajo de ingeniería de datos de extremo a extremo:
- Ingesta en capa de staging.
- Modelo de dimensiones y hechos (Arquitectura en Estrella).
- Capa semántica para facilitar el análisis de negocio.
- Validaciones de calidad y lógica avanzada (Triggers, Procedures y Functions).

## 2. Alcance del Dataset
El proyecto utiliza tres fuentes de datos principales que permiten un análisis tridimensional:
- `stg_anime`: Metadatos de más de 10,000 obras (títulos, estudios, géneros).
- `stg_users`: Perfiles demográficos anonimizados (género, localización).
- `stg_user_scores`: Más de 50,000 interacciones reales con puntuaciones y estados.

## 3. Preguntas de Negocio
El análisis se ha estructurado para responder a cuatro pilares estratégicos:
- **Q1. Dinámicas de Popularidad:** Identificar géneros y estudios que dominan el mercado por volumen de interacciones.
- **Q2. Calidad vs. Consenso:** Detectar obras con notas altas pero gran división de opiniones (polarización estadística).
- **Q3. Comportamiento Demográfico:** Analizar sesgos de género en la forma de puntuar contenidos específicos.
- **Q4. Fidelidad de Usuario:** Evaluar qué formatos (TV, Movie, OVA) logran mayor satisfacción y retención.

## 4. Estructura del Repositorio
```text
anime_sql_project/
  data/
    *.csv                 # Datos fuente originales
  sql/
    01_schema.sql         # Definición de tablas stg, dim y fct
    02_load_staging.sql   # Validación post-importación de CSV
    03_transform_core.sql # Limpieza, tipado y carga del modelo estrella
    04_semantic_views.sql # Vistas enriquecidas para la capa de negocio
    05_analysis_queries.sql # Bloque de 12 consultas de análisis
    06_quality_checks.sql  # Control de nulos, duplicados e integridad
    07_advanced_sql.sql    # Lógica avanzada: Procedures, Functions y Triggers
  README.md               # Documentación del proyecto
  ```
  
## 5. Arquitectura SQL (Layered Approach)

### Capa 1: Staging (`stg_*`)
Carga cruda de los archivos CSV. Se ha diseñado para evitar fallos por tipos de datos, permitiendo manejar valores nulos (`\N`) o caracteres especiales antes de la limpieza profunda.

### Capa 2: Modelo Core (`dim_*`, `fct_*`)
- **Dimensiones:** `dim_anime` y `dim_users`. Se limpian títulos multilingües y se normalizan campos multievaluados (estudios y géneros) mediante lógica de strings.
- **Hechos:** `fct_user_scores`. Contiene el grano más fino de la actividad: la relación única entre usuario, obra y calificación, permitiendo agregaciones precisas.

### Capa 3: Capa Semántica (`vw_*`)
Vistas como `vw_anime_scores_enriched` que exponen tablas listas para negocio. Esta capa desacopla el modelo físico del análisis, evitando la necesidad de realizar JOINs complejos de forma repetitiva.

## 6. Hallazgos Analíticos Clave

### Hallazgo 1: El Fenómeno de la Polarización (SAO Effect)
Mediante el análisis de desviación estándar (`score_stddev`), identificamos que obras como **Sword Art Online** presentan una fragmentación extrema (2.32), indicando que es una obra de "amor u odio". En contraste, clásicos como **Death Note** mantienen un consenso mucho más sólido (1.51).

### Hallazgo 2: Sesgo de Género en la Valoración
Los datos revelan que los hombres puntúan, de media, **0.24 puntos por encima** de las mujeres de forma transversal. Esto sugiere que el público femenino actúa como un "juez más estricto", otorgando notas altas con mayor selectividad que el público masculino.

### Hallazgo 3: El "Loyalty Gap" en Formatos Cortos
Las películas muestran una brecha de satisfacción de casi **4 puntos** entre quienes las completan y quienes las abandonan. Esto demuestra que las películas son productos con un factor de enganche crítico: o cautivan rápidamente o generan un rechazo frontal.

## 7. Calidad y Validación de Datos
Se han implementado chequeos explícitos de integridad en `sql/06_quality_checks.sql`:
- **Validación de Rangos:** Control estricto de que las puntuaciones se mantienen entre 1 y 10 (reforzado mediante Triggers).
- **Detección de Huérfanos:** Verificación de que no existan calificaciones vinculadas a usuarios o animes inexistentes.
- **Normalización de Texto:** Uso de lógicas de extracción (`SUBSTRING_INDEX`) para asignar crédito al estudio/género principal en campos multievaluados.

## 8. Componente de SQL Avanzado
Para dotar de inteligencia y automatización a la base de datos, se han implementado:
- **Stored Procedure (`sp_refresh_anime_stats`)**: Automatiza la limpieza de cadenas y la normalización de dimensiones bajo una transacción segura, garantizando la consistencia del modelo.
- **Function (`fn_get_anime_status`)**: Clasifica dinámicamente el sentimiento del mercado (Consensus/Neutral/Controversial) basándose en la varianza estadística de los votos.
- **Trigger (`trg_validate_score`)**: Vigilante de integridad que bloquea entradas inválidas en tiempo real y gestiona automáticamente los metadatos de ingesta (`ingested_at`).

## 9. Elección del Motor: MySQL
A diferencia de soluciones embebidas como SQLite, se ha optado por **MySQL** por las siguientes razones de arquitectura:
- **Escalabilidad:** El volumen de interacciones (puntuaciones) requiere un motor que gestione eficientemente índices y transacciones complejas.
- **Funcionalidades Avanzadas:** MySQL permite el uso de **Triggers** y **Stored Procedures** robustos, fundamentales para la automatización del pipeline en este proyecto.
- **Entorno Profesional:** Simula un entorno de producción real donde los datos no residen en un archivo local, sino en un servidor dedicado.

## 10. Guía de Reproducción y Uso (Modo Demo)
Para que el proyecto sea totalmente reproducible, se recomienda seguir este flujo:

### Reconstrucción desde cero:
1. Crear la base de datos `anime_project_sql`.
2. Ejecutar `01_schema.sql` (Cuidado: es **destructivo**, borra tablas existentes).
3. Importar los archivos CSV en las tablas `stg_` (vía Import Wizard o `LOAD DATA`).
4. Ejecutar en orden los scripts `02`, `03`, `04` y `07`.

### Presentación en vivo:
1. Conectar a la instancia y mostrar la vista enriquecida `vw_anime_scores_enriched`.
2. Ejecutar el script `05_analysis_queries.sql` para mostrar los hallazgos.
3. Probar el **Trigger** de validación intentando insertar una nota fuera de rango (ej. 50).

## 11. Notas sobre el Dataset y Limitaciones
- **Jerarquía:** Se asume que el primer estudio/género listado es el principal.
- **Temporalidad:** Datos limitados hasta 2018; no incluye tendencias de la década actual.
- **Sesgo de Muestra:** El 65% de los usuarios son hombres, lo que influye en los rankings de popularidad global.

## 12. Evaluación Final y Conclusiones
Este proyecto demuestra la capacidad de gestionar un ecosistema de datos complejo, aplicando criterios de ingeniería para garantizar que la información sea limpia y accionable. La combinación de un modelo en estrella robusto con análisis estadísticos (como la desviación estándar para medir controversia) permite extraer *insights* que van más allá de los promedios simples, revelando comportamientos reales de la comunidad de usuarios.