WITH raw_parseado AS (
  SELECT
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(0)]) AS fecha_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(1)]), '') AS zona_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(2)]), '') AS provincia_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(3)]), '') AS sexo_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(4)]), '') AS gedad_raw,
    NULLIF(TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(5)]), '') AS nom_vacuna_raw,
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(6)]) AS primera_raw,
    TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(7)]) AS segunda_raw,
    SAFE.PARSE_DATE('%d/%m/%Y', TRIM(SPLIT(string_field_0, ';')[SAFE_OFFSET(0)])) AS fecha_dmy
  FROM `vacunacion19.vacunacion_covid19.Vacuna_Covid19`
  WHERE string_field_0 IS NOT NULL
),
antes_resumen AS (
  SELECT
    'ANTES (Vacuna_Covid19)' AS etapa,
    COUNT(*) AS total_filas,
    COUNTIF(LOWER(fecha_raw) = 'fecha_vacuna') AS filas_encabezado_excluidas,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND fecha_dmy IS NULL) AS fechas_invalidas_excluidas,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND (fecha_dmy < DATE '2021-01-01' OR fecha_dmy > DATE '2021-12-31')) AS fechas_fuera_2021,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND zona_raw IS NULL) AS vacios_o_nulos_zona,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND provincia_raw IS NULL) AS vacios_o_nulos_provincia,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND sexo_raw IS NULL) AS vacios_o_nulos_sexo,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND gedad_raw IS NULL) AS vacios_o_nulos_gedad,
    COUNTIF(LOWER(fecha_raw) != 'fecha_vacuna' AND nom_vacuna_raw IS NULL) AS vacios_o_nulos_vacuna,
    SUM(COALESCE(SAFE_CAST(primera_raw AS INT64), 0)) AS suma_primera_dosis,
    SUM(COALESCE(SAFE_CAST(segunda_raw AS INT64), 0)) AS suma_segunda_dosis,
    SUM(COALESCE(SAFE_CAST(primera_raw AS INT64), 0) + COALESCE(SAFE_CAST(segunda_raw AS INT64), 0)) AS suma_total_dosis
  FROM raw_parseado
),
despues_resumen AS (
  SELECT
    'DESPUES (clean_vacuna_covid_2021)' AS etapa,
    COUNT(*) AS total_filas,
    0 AS filas_encabezado_excluidas,
    COUNTIF(fecha_vacuna IS NULL) AS fechas_invalidas_excluidas,
    COUNTIF(fecha_vacuna < DATE '2021-01-01' OR fecha_vacuna > DATE '2021-12-31') AS fechas_fuera_2021,
    COUNTIF(zona = 'SIN DATO' OR zona IS NULL) AS vacios_o_nulos_zona,
    COUNTIF(provincia = 'SIN DATO' OR provincia IS NULL) AS vacios_o_nulos_provincia,
    COUNTIF(LOWER(sexo) = 'sin dato' OR sexo IS NULL) AS vacios_o_nulos_sexo,
    COUNTIF(LOWER(grupo_edad) = 'sin dato' OR grupo_edad IS NULL) AS vacios_o_nulos_gedad,
    COUNTIF(nombre_vacuna = 'SIN DATO' OR nombre_vacuna IS NULL) AS vacios_o_nulos_vacuna,
    SUM(primera_dosis) AS suma_primera_dosis,
    SUM(segunda_dosis) AS suma_segunda_dosis,
    SUM(total_dosis) AS suma_total_dosis
  FROM `vacunacion19.vacunacion_covid19.clean_vacuna_covid_2021`
)
SELECT * FROM antes_resumen
UNION ALL
SELECT * FROM despues_resumen;
