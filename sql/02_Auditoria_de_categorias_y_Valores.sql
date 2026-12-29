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
SELECT 'zona' AS dimension, zona AS valor, COUNT(*) AS filas, SUM(primera_dosis) AS prim, SUM(segunda_dosis) AS seg
FROM `vacunacion19.vacunacion_covid19.clean_vacuna_covid_2021`
GROUP BY zona
UNION ALL
SELECT 'sexo', sexo, COUNT(*), SUM(primera_dosis), SUM(segunda_dosis)
FROM `vacunacion19.vacunacion_covid19.clean_vacuna_covid_2021`
GROUP BY sexo
UNION ALL
SELECT 'nombre_vacuna', nombre_vacuna, COUNT(*), SUM(primera_dosis), SUM(segunda_dosis)
FROM `vacunacion19.vacunacion_covid19.clean_vacuna_covid_2021`
GROUP BY nombre_vacuna
ORDER BY dimension, filas DESC;
