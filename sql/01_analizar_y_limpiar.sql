ALTER TABLE `vacunacion19.vacunacion_covid19.Vacuna_Covid19`
RENAME TO `Vacuna_Covid19_RAW`;
CREATE OR REPLACcE TABLE `vacunacion19.vacunacion_covid19.clean_vacuna_covid_2021` AS
WITH raw_split AS (
  SELECT
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(0)]) AS fecha_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(1)]), '') AS zona_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(2)]), '') AS provincia_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(3)]), '') AS sexo_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(4)]), '') AS gedad_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(5)]), '') AS nom_vacuna_raw,
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(6)]) AS primera_raw,
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(7)]) AS segunda_raw
  FROM `vacunacion19.vacunacion_covid19.Vacuna_Covid19`
  WHERE string_field_0 IS NOT NULL
)
SELECT
  SAFE.PARSE_DATE('%d/%m/%Y', fecha_raw) AS fecha_vacuna,
  zona_raw AS zona,
  provincia_raw AS provincia,
  sexo_raw AS sexo,
  gedad_raw AS gedad,
  nom_vacuna_raw AS nom_vacuna,
  COALESCE(SAFE_CAST(primera_raw AS INT64), 0) AS primera,
  COALESCE(SAFE_CAST(segunda_raw AS INT64), 0) AS segunda
FROM raw_split
WHERE LOWER(fecha_raw) != 'fecha_vacuna';
============================================================================
-- Script: 01_parse_clean_vacuna_covid_2021.sql
-- Proyecto: Vacunación COVID-19 Ecuador 2021 (MSP_VACUNA_COVID_2021.csv)
-- Verificación de formato de fecha (DD/MM/YYYY vs. MM/DD/YYYY):
--   - Se evalúa fecha_raw contra '%d/%m/%Y' (DMY) y '%m/%d/%Y' (MDY) sobre las
--     filas válidas (excluyendo encabezado 'fecha_vacuna').
--   - Criterio aplicado: se adopta '%d/%m/%Y' por convención local en Ecuador,
--     continuidad de serie diaria y cobertura completa sin pérdida de días > 12.
-- ============================================================================

CREATE OR REPLACE TABLE `vacunacion19.vacunacion_covid19.clean_vacuna_covid_2021` AS
WITH raw_split AS (
  SELECT
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(0)]) AS fecha_raw,
    NULLIF(REGEXP_REPLACE(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(1)]), r'\s+', ' '), '') AS zona_raw,
    NULLIF(REGEXP_REPLACE(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(2)]), r'\s+', ' '), '') AS provincia_raw,
    NULLIF(REGEXP_REPLACE(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(3)]), r'\s+', ' '), '') AS sexo_raw,
    NULLIF(REGEXP_REPLACE(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(4)]), r'\s+', ' '), '') AS gedad_raw,
    NULLIF(REGEXP_REPLACE(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(5)]), r'\s+', ' '), '') AS nom_vacuna_raw,
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(6)]) AS primera_raw,
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(7)]) AS segunda_raw
  FROM `vacunacion19.vacunacion_covid19.Vacuna_Covid19`
  WHERE string_field_0 IS NOT NULL
),
validacion_fechas AS (
  SELECT
    *,
    SAFE.PARSE_DATE('%d/%m/%Y', fecha_raw) AS fecha_dmy,
    SAFE.PARSE_DATE('%m/%d/%Y', fecha_raw) AS fecha_mdy,
    -- Marca filas donde ambos formatos son válidos pero producen fechas distintas (día y mes <= 12)
    (
      SAFE.PARSE_DATE('%d/%m/%Y', fecha_raw) IS NOT NULL
      AND SAFE.PARSE_DATE('%m/%d/%Y', fecha_raw) IS NOT NULL
      AND SAFE.PARSE_DATE('%d/%m/%Y', fecha_raw) != SAFE.PARSE_DATE('%m/%d/%Y', fecha_raw)
    ) AS es_fecha_ambigua_dmy_mdy
  FROM raw_split
  WHERE LOWER(fecha_raw) != 'fecha_vacuna'
),
estandarizado AS (
  SELECT
    -- Conversión definitiva a DATE bajo DD/MM/YYYY; se conserva además fecha_mdy y
    -- es_fecha_ambigua_dmy_mdy como trazabilidad de auditoría dentro de la tabla.
    fecha_dmy AS fecha_vacuna,
    fecha_mdy AS fecha_alternativa_mdy_auditoria,
    es_fecha_ambigua_dmy_mdy,

    -- Estandarización uniforme de dimensiones categóricas
    COALESCE(UPPER(zona_raw), 'SIN DATO') AS zona,
    COALESCE(UPPER(provincia_raw), 'SIN DATO') AS provincia,
    COALESCE(INITCAP(LOWER(sexo_raw)), 'Sin Dato') AS sexo,
    COALESCE(gedad_raw, 'Sin Dato') AS grupo_edad,
    COALESCE(UPPER(nom_vacuna_raw), 'SIN DATO') AS nombre_vacuna,

    -- Casteo seguro a entero de 64 bits
    COALESCE(SAFE_CAST(primera_raw AS INT64), 0) AS primera_dosis,
    COALESCE(SAFE_CAST(segunda_raw AS INT64), 0) AS segunda_dosis
  FROM validacion_fechas
)
SELECT
  fecha_vacuna,
  fecha_alternativa_mdy_auditoria,
  es_fecha_ambigua_dmy_mdy,
  EXTRACT(YEAR FROM fecha_vacuna) AS anio,
  EXTRACT(MONTH FROM fecha_vacuna) AS mes,
  FORMAT_DATE('%Y-%m', fecha_vacuna) AS anio_mes,
  EXTRACT(ISOWEEK FROM fecha_vacuna) AS semana_iso,
  EXTRACT(DAYOFWEEK FROM fecha_vacuna) AS dia_semana_num, -- 1 = Domingo, 7 = Sábado
  CASE EXTRACT(DAYOFWEEK FROM fecha_vacuna)
    WHEN 1 THEN 'Domingo'
    WHEN 2 THEN 'Lunes'
    WHEN 3 THEN 'Martes'
    WHEN 4 THEN 'Miércoles'
    WHEN 5 THEN 'Jueves'
    WHEN 6 THEN 'Viernes'
    WHEN 7 THEN 'Sábado'
  END AS dia_semana_nombre,
  EXTRACT(DAYOFWEEK FROM fecha_vacuna) IN (1, 7) AS es_fin_de_semana,
  zona,
  provincia,
  sexo,
  grupo_edad,
  nombre_vacuna,
  primera_dosis,
  segunda_dosis,
  (primera_dosis + segunda_dosis) AS total_dosis
FROM estandarizado;
