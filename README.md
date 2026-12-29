# Análisis Descriptivo: Vacunación COVID-19 en Ecuador (2021)
Este repositorio forma parte de un analisis que realizo a una base de datos pública con cifras de vacunación en Ecuador durante el primer semestre de 2021.


Análisis exploratorio, auditoría de calidad de datos y visualización interactiva de la campaña de vacunación contra el COVID-19 en Ecuador durante el primer semestre de 2021, utilizando el conjunto de datos abiertos del Ministerio de Salud Pública (`MSP_VACUNA_COVID_2021.csv`).

*Dashboard interactivo en Tableau Public:*
https://public.tableau.com/views/MapadeVacunacinCOVID192021/Dashboard2?:language=es-ES&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link

---

## 1. Objetivo y alcance
Este proyecto tiene un enfoque **estrictamente descriptivo**. El objetivo es documentar, limpiar y visualizar la métrica de vacunación ejecutada entre el **21 de enero y el 30 de junio de 2021**, organizando los registros por:
* Total nacional de dosis aplicadas (primeras dosis, segundas dosis y esquemas completados).
* Distribución geográfica por provincia y zona.
* Nivel de demanda y velocidad de inmunización por semana.

*Nota de alcance:* Los datos son agregados y no incluyen variables de abastecimiento, logística ni capacidad instalada por centro; por lo tanto, el estudio no emite recomendaciones prescriptivas sobre políticas del sistema nacional de salud, sino observaciones descriptivas y mejoras técnicas para la calidad del registro.

---

## 2. Fuente de datos y limitaciones
* **Fuente:** Ministerio de Salud Pública del Ecuador (MSP) — Archivo abierto `MSP_VACUNA_COVID_2021.csv` (delimitado por punto y coma `;`, 8 campos principales).
* **Volumen auditado:** `233,765` filas totales → **`233,764` registros válidos** tras excluir la fila de encabezado en Google BigQuery (`vacunacion19` → `clean_vacuna_covid_2021`).
* **Limitaciones identificadas:**
  * **Ambigüedad en fechas:** Se detectaron **`77,220` registros** con formatos ambiguos entre `DD/MM/YYYY` y `MM/DD/YYYY` durante la auditoría temporal (ver `sql/02_Auditoria_de_categorias_y_Valores.sql`).
  * **Datos agregados:** Al no contar con identificadores únicos de pacientes, en algunos cortes agregados aparecen segundas dosis sin su correspondiente primera dosis en la misma agrupación.
  * **Censura temporal:** El corte abarca únicamente hasta el 30 de junio de 2021; los esquemas completados posteriores a esa fecha no están reflejados.

---

## 3. Vistas del Dashboard (Tableau Public)

### Mapa de vacunación por provincia
![Mapa de vacunación COVID-19 en Ecuador](dashboards/01_Mapa_de_Vacunacion.png)

### Velocidad de inmunización y demanda semanal
![Velocidad de inmunización por vacuna](dashboards/05__Flujo_de_Vacunacion.png)

### Matriz de brecha de seguimiento por provincia
![Matriz de brecha de seguimiento por provincia](dashboards/04_Esquema_Completado_tabla.png)

---

## 4. Hallazgos principales
1. **Concentración territorial:** Las provincias de Pichincha, Guayas, Manabí, Azuay y Loja concentraron el 63% del total nacional de dosis aplicadas.
2. **Evolución semanal de la demanda:** Se observó un incremento sostenido a partir de la semana 17 (última semana de Abril), alcanzando el pico de dosis en con valores mayores a 50K.
3. **Brecha entre primeras y segundas dosis:** La diferencia entre primeras dosis y segundas dosis refleja que Pfizer tuvo mayores puntuaciones en cuanto a esquemas vacunatorios completos.
4. **Calidad del registro:** El `33.0%` de las filas (`77,220 / 233,764`) requirió validación adicional por formato de fecha no estandarizado.

---

## 5. Estructura del repositorio
```text
├── README.md                  # Narrativa, alcance, limitaciones y vistas principales
├── LICENSE                    # Licencia MIT (cubre únicamente código y documentación)
├── dashboards/                # Capturas limpias del dashboard en Tableau Public
├── sql/                       # Scripts numerados en GoogleSQL (BigQuery)
│   ├── 01_analizar_y_limpiar.sql
│   ├── 02_Auditoria_de_categorias_y_Valores.sql
│   └── 03_metricas_de_conciliacion.sql

*David Bananero*
