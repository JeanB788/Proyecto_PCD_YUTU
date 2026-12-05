# Documentación de Datos (`data/README_datos.md`)

## 1. Ficha de la Fuente de Datos
* **Conjunto de datos:** *Trending YouTube Video Statistics* (subconjunto de México).
* **Plataforma / Institución:** Kaggle (recopilado originalmente a partir de la YouTube Data API).
* **URL exacta:** `https://www.kaggle.com/datasets/datasnaek/youtube-new`
* **Fecha de consulta / descarga:** `2026-11-26`
* **Licencia:** `CC0: Public Domain`
* **Método de obtención e importación:** Descarga directa desde Kaggle y carga reproducible por código mediante rutas relativas en `scripts/R/01_lectura_datos.R` (`readr::read_csv()` con codificación `Latin1` y `jsonlite::fromJSON()`). Dado que los archivos crudos pesan menos de 50 MB, se incluyen en `data/raw/`.

---

## 2. Inventario de Archivos

### 2.1 Datos crudos (`data/raw/`)
| Archivo | Tamaño | Estructura | Descripción |
| :--- | :--- | :--- | :--- |
| `MXvideos.csv` | 43.10 MB (45,191,541 bytes) | 40,451 filas × 16 columnas | Registros diarios de videos en la lista de tendencias de YouTube en México. |
| `MX_category_id.json` | 7.72 KB (7,910 bytes) | 31 categorías | Catálogo oficial de `category_id` y nombre de categoría (`snippet$title`) para México. |

### 2.2 Datos procesados (`data/processed/`)
| Archivo | Generado por | Filas × Columnas | Descripción |
| :--- | :--- | :--- | :--- |
| `01_crudo_unido.rds` | `scripts/R/01_lectura_datos.R` | 40,451 × 17 | Unión (`left_join`) de `MXvideos.csv` con `MX_category_id.json` por `category_id`. Presenta 252 registros sin categoría (`category_id == 29`). |
| `02_limpio.rds` | `scripts/R/02_limpieza_datos.R` | 33,512 × 12 | Videos únicos tras reparar UTF-8 en `title`, imputar categoría 29 como `"Nonprofits & Activism"`, eliminar 516 `video_id` corruptos y deduplicar conservando el pico máximo de `views`. |
| `02_caracteristicas_titulos.rds` | `scripts/R/02_limpieza_datos.R` | 33,512 × 14 | Rasgos textuales extraídos de `title` mediante expresiones regulares (`stringr`). |

---

## 3. Unidad de Observación, Tamaño y Cobertura Temporal
* **Unidad de observación (crudo):** registro de video en tendencia por fecha (`video_id` + `trending_date`). Un mismo video puede repetirse en días sucesivos (entre 1 y 4 días).
* **Unidad de observación (limpio):** video único (`video_id`) en su día de máximo número de vistas.
* **Tamaño de muestra (`n`):**
  * Crudo: `40,451` registros.
  * Descartados por `video_id` corrupto (inician con `#` o longitud distinta de 11 caracteres): `516` (`1.28%`).
  * Final deduplicado: `33,512` videos únicos (`0` valores faltantes).
* **Periodo temporal cubierto:**
  * Fechas en tendencia (`trending_date`): del `2017-11-14` al `2018-06-14`.
  * Fechas de publicación (`publish_time`): del `2009-10-07` al `2018-06-14`.

---

## 4. Listado de Variables Crudas (`MXvideos.csv`)

| Variable | Tipo original | Faltantes (`NA`) | Descripción |
| :--- | :--- | :--- | :--- |
| `video_id` | Texto | 0 | Identificador único de 11 caracteres del video en YouTube. |
| `trending_date` | Texto (`yy.dd.mm`) | 0 | Fecha en la que el video apareció en tendencias (convertida a `Date` en limpieza). |
| `title` | Texto | 0 | Título del video tal como aparece en la plataforma. |
| `channel_title` | Texto | 0 | Nombre del canal que publicó el video. |
| `category_id` | Entero | 0 | Código numérico de la categoría del video (se cruza con `MX_category_id.json`). |
| `publish_time` | Fecha-hora (`POSIXct`) | 0 | Fecha y hora de publicación original del video. |
| `tags` | Texto | 0 | Etiquetas declaradas por el creador separadas por `\|` (descartada en limpieza). |
| `views` | Entero | 0 | Número acumulado de visualizaciones al corte de `trending_date`. |
| `likes` | Entero | 0 | Número acumulado de "me gusta". |
| `dislikes` | Entero | 0 | Número acumulado de "no me gusta". |
| `comment_count` | Entero | 0 | Número acumulado de comentarios. |
| `thumbnail_link` | Texto | 0 | URL de la miniatura del video (descartada en limpieza). |
| `comments_disabled` | Lógico | 0 | Indica si el canal deshabilitó los comentarios (descartada en limpieza). |
| `ratings_disabled` | Lógico | 0 | Indica si el canal ocultó likes/dislikes (descartada en limpieza). |
| `video_error_or_removed` | Lógico | 0 | Indica si el video fue eliminado o presentó error (descartada en limpieza). |
| `description` | Texto | 4,224 | Descripción textual del video (descartada en limpieza). |

> Para la definición operacional exacta, expresiones regulares y fórmulas de las variables derivadas (`pct_mayusculas`, `usa_exclamacion`, tasas de interacción, etc.), consultar [`docs/variables.md`](../docs/variables.md).

---

## 5. Limitaciones y Notas de Calidad de la Fuente
1. **Sesgo de selección:** El dataset incluye exclusivamente videos que lograron entrar a la lista de tendencias de México; los resultados no son generalizables al universo total de videos de YouTube.
2. **Codificación de caracteres:** `MXvideos.csv` contiene secuencias UTF-8 mal codificadas en `Latin1` dentro de `title`, corregidas programáticamente mediante `reparar_utf8()` en `02_limpieza_datos.R`.
3. **Corrupción de identificadores:** 516 registros presentan `video_id` corruptos (como `#NAME?` por apertura previa en hojas de cálculo) y se filtran por código.
4. **Categoría ausente en el catálogo JSON:** `MX_category_id.json` omite el código `29` (252 registros), por lo que se asigna explícitamente `"Nonprofits & Activism"` en la etapa de limpieza.
