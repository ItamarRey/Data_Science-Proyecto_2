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

**Nota sobre el Dataset:** Debido al tamaño de los archivos originales y las políticas de almacenamiento de GitHub, los archivos `.csv` no se incluyen en este repositorio. 

**Instrucciones de descarga:**
1. Descargue el dataset completo desde Kaggle: [MyAnimeList Dataset (2018)](https://www.kaggle.com/datasets/azathoth42/myanimelist).
2. Extraiga los archivos `AnimeList.csv`, `UserList.csv` y `UserAnimeList.csv`.
3. Colóquelos dentro de la carpeta `/data` de este proyecto antes de iniciar el proceso de carga y transformación.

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
Carga cruda de los archivos CSV. Se ha diseñado para evitar fallos por tipos de datos, permitiendo manejar valores nulos (`\N`) o caracteres especiales antes de la limpieza profunda en las siguientes capas.

### Capa 2: Modelo Core (`dim_*`, `fct_*`)
- **Dimensiones:** `dim_anime` y `dim_users`. Se limpian títulos multilingües y se normalizan campos mediante lógica de strings.
- **Hechos:** `fct_user_scores`. Contiene el grano más fino de la actividad: la relación única entre usuario, obra y calificación, permitiendo agregaciones precisas.

### Capa 3: Capa Semántica (`vw_*`)
Vistas como `vw_anime_scores_enriched` que exponen tablas listas para negocio. Esta capa desacopla el modelo físico del análisis, evitando la necesidad de realizar JOINs complejos de forma repetitiva.

## 6. Lógica de Transformación y Limpieza (`03_transform_core.sql`)
Esta es la fase crítica donde los datos de Staging se convierten en información de calidad. Se han aplicado técnicas avanzadas para resolver inconsistencias del dataset original:

- **Normalización de Fechas:** Implementación de `STR_TO_DATE` combinada con `NULLIF(TRIM(date), '')` para convertir strings sucios en tipos `DATE` válidos, evitando errores de truncado (Error 1292) en campos como `join_date`.
- **Garantía de Unicidad:** Uso de `SELECT DISTINCT` y comandos `TRUNCATE TABLE` preventivos para asegurar que cada interacción sea única, eliminando duplicados que sesgarían los promedios de las notas.
- **Limpieza de Strings:** Aplicación de `TRIM()` y filtros `REGEXP` para asegurar que los IDs sean numéricos y los nombres de usuario no contengan espacios en blanco invisibles.
- **Gestión de Nulos:** Conversión de celdas vacías de los CSVs en `NULL` lógicos de SQL, permitiendo que las funciones de agregación (`AVG`, `COUNT`) operen con precisión matemática.

## 7. Hallazgos Analíticos Clave

### Hallazgo 1: El Fenómeno de la Polarización (SAO Effect)
Mediante el análisis de desviación estándar (`score_stddev`), identificamos que ciertas obras presentan una fragmentación extrema, indicando que son obras de "amor u odio". En contraste, los clásicos mantienen un consenso sólido.

### Hallazgo 2: Sesgo de Género en la Valoración
Los datos revelan que los hombres puntúan, de media, **0.24 puntos por encima** de las mujeres de forma transversal. Esto sugiere que el público femenino actúa como un "juez más estricto", otorgando notas altas con mayor selectividad.

### Hallazgo 3: El "Loyalty Gap" en Formatos Cortos
Las películas muestran una brecha de satisfacción crítica entre quienes las completan y quienes las abandonan, demostrando un factor de enganche muy polarizado en comparación con las series de TV.

## 8. Calidad y Validación de Datos
Se han implementado chequeos explícitos de integridad en `sql/06_quality_checks.sql`:
- **Validación de Rangos:** Control estricto de que las puntuaciones se mantienen entre 0 y 10.
- **Detección de Huérfanos:** Verificación mediante `LEFT JOIN` de que no existan calificaciones vinculadas a usuarios o animes inexistentes en las dimensiones.
- **Análisis de Cobertura:** Monitoreo del campo `aired` para identificar el volumen de datos faltantes (~11%) y decidir su exclusión de análisis temporales para no sesgar resultados.

## 9. Componente de SQL Avanzado
Para dotar de inteligencia y automatización a la base de datos:
- **Stored Procedure (`sp_refresh_anime_stats`)**: Automatiza la limpieza de cadenas y la normalización bajo una transacción segura.
- **Function (`fn_get_anime_status`)**: Clasifica dinámicamente el sentimiento del mercado (Consensus/Neutral/Controversial).
- **Trigger (`trg_validate_score`)**: Vigilante de integridad que bloquea entradas inválidas en tiempo real.

## 10. Elección del Motor: MySQL
Se ha optado por **MySQL** por las siguientes razones de arquitectura:
- **Escalabilidad:** Gestión eficiente de índices y transacciones para grandes volúmenes de interacciones.
- **Funcionalidades:** Soporte robusto para **Triggers** y **Procedures**, fundamentales para la automatización del pipeline.
- **Entorno Profesional:** Simulación de un entorno de producción real cliente-servidor.

## 11. Guía de Reproducción y Uso
1. Crear la base de datos `anime_project_sql`.
2. Ejecutar `01_schema.sql` (Cuidado: borra tablas existentes).
3. Importar los archivos CSV en las tablas `stg_`.
4. Ejecutar en orden los scripts `02`, `03`, `04` y `07`.
5. Consultar `05_analysis_queries.sql` para visualizar los hallazgos.

## 12. Notas sobre el Dataset y Limitaciones
- **Temporalidad:** Datos hasta 2018; no incluye tendencias de la década actual.
- **Sesgo de Muestra:** El 65% de los usuarios son hombres, lo que influye en los rankings de popularidad global.

## 13. Evaluación Final y Conclusiones
Este proyecto demuestra la capacidad de gestionar un ecosistema de datos complejo, aplicando criterios de ingeniería para garantizar que la información sea limpia y accionable. La combinación de un modelo en estrella robusto con análisis de calidad constante asegura que los *insights* extraídos sean técnica y estadísticamente fiables.