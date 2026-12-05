# Operacionalización de Variables — Proyecto P7: Títulos y popularidad de videos

## 1. Fuente, Unidad de Observación y Cobertura
* **Fuente primaria:** *Trending YouTube Video Statistics* (Kaggle — archivo de México: `data/raw/MXvideos.csv` y catálogo `data/raw/MX_category_id.json`).
* **Periodo cubierto (`trending_date`):** del `2017-11-14` al `2018-06-14` (fechas de publicación `publish_time` entre `2009-10-07` y `2018-06-14`).
* **Unidad de observación:** video único en tendencia en México (`video_id`), conservando el registro correspondiente a su pico máximo de visualizaciones (`slice_max(views, n = 1, with_ties = FALSE)`).
* **Tamaño de muestra:**
  * Registros crudos importados (`01_crudo_unido.rds`): `n = 40,451`.
  * Registros descartados por `video_id` corrupto (inician con `#` o longitud ≠ 11 caracteres): `516` (`1.28%`).
  * Videos únicos finales (`02_limpio.rds` y `02_caracteristicas_titulos.rds`): `n = 33,512` (sin valores `NA` en ninguna columna).

---

## 2. Variables Independientes: Rasgos del Título
Extraídas de la columna `title` (previa reparación de codificación UTF-8/Latin1) en `scripts/R/02_limpieza_datos.R` y almacenadas en `data/processed/02_caracteristicas_titulos.rds` (salvo `longitud_titulo`, calculada en `scripts/R/03_analisis_exploratorio.R`).

| Variable | Archivo / Script | Tipo / Escala | Definición operacional (código R / regex) | Rango observado |
| :--- | :--- | :--- | :--- | :--- |
| `caracteres_sin_espacios` | `02_caracteristicas_titulos.rds` | Numérica discreta | Longitud del título excluyendo espacios en blanco: `str_length(str_remove_all(title, "\\s+"))` | 1 a 97 |
| `longitud_titulo` | `03_analisis_exploratorio.R` | Numérica discreta | Longitud total del título incluyendo espacios y símbolos: `nchar(title, type = "chars")` | ≥ 1 |
| `num_palabras` | `02_caracteristicas_titulos.rds` | Numérica discreta | Conteo de tokens separados por espacio tras normalizar espacios múltiples: `str_count(str_squish(title), "\\S+")` | 1 a 23 |
| `num_letras` | `02_caracteristicas_titulos.rds` | Numérica discreta | Conteo de caracteres alfabéticos: `str_count(title, "[[:alpha:]]")` | 0 a 95 |
| `pct_letras` | `02_caracteristicas_titulos.rds` | Numérica continua (%) | Porcentaje de letras respecto a caracteres sin espacios: `round((num_letras / caracteres_sin_espacios) * 100, 2)` (`0` si denominador = 0) | 0.00% a 100.00% |
| `num_mayusculas` | `02_caracteristicas_titulos.rds` | Numérica discreta | Conteo de letras en mayúscula: `str_count(title, "[[:upper:]]")` | 0 a 85 |
| `pct_mayusculas` | `02_caracteristicas_titulos.rds` | Numérica continua (%) | Porcentaje de mayúsculas sobre caracteres sin espacios: `round((num_mayusculas / caracteres_sin_espacios) * 100, 2)` (`0` si denominador = 0) | 0.00% a 100.00% |
| `usa_exclamacion` | `02_caracteristicas_titulos.rds` | Binaria (`logical`) | Presencia de signos de exclamación de apertura o cierre: `str_detect(title, "[!¡]")` | `TRUE` / `FALSE` |
| `usa_interrogacion` | `02_caracteristicas_titulos.rds` | Binaria (`logical`) | Presencia de signos de interrogación: `str_detect(title, "[?¿]")` | `TRUE` / `FALSE` |
| `incluye_numeros` | `02_caracteristicas_titulos.rds` | Binaria (`logical`) | Presencia de al menos un dígito arábigo: `str_detect(title, "[0-9]")` | `TRUE` / `FALSE` |
| `usa_separadores` | `02_caracteristicas_titulos.rds` | Binaria (`logical`) | Presencia de delimitadores editoriales (`\|`, `:`, `[`, `]`, `(`, `)`): `str_detect(title, "[|:\\[\\]()]")` | `TRUE` / `FALSE` |
| `usa_emojis` | `02_caracteristicas_titulos.rds` | Binaria (`logical`) | Presencia de pictogramas/emojis Unicode: `str_detect(title, "\\p{Extended_Pictographic}")` | `TRUE` / `FALSE` |
| `usa_hashtags` | `02_caracteristicas_titulos.rds` | Binaria (`logical`) | Presencia de etiquetas tipo `#texto`: `str_detect(title, "#\\w+")` | `TRUE` / `FALSE` |

---

## 3. Variables Dependientes: Popularidad e Interacción
Las métricas base provienen de `data/processed/02_limpio.rds`. Las tasas relativas se construyen en `scripts/R/03_analisis_exploratorio.R`.

| Variable | Origen | Tipo / Escala | Definición operacional y fórmula | Rango / Nota |
| :--- | :--- | :--- | :--- | :--- |
| `views` | `02_limpio.rds` | Numérica discreta | Conteo total de reproducciones en el pico de tendencia del video. | 157 a 100,912,384 (0 registros ≤ 0) |
| `likes` | `02_limpio.rds` | Numérica discreta | Conteo total de "me gusta". | 0 a 4,470,923 (554 ceros) |
| `dislikes` | `02_limpio.rds` | Numérica discreta | Conteo total de "no me gusta". | 0 a 1,353,667 (881 ceros) |
| `comment_count` | `02_limpio.rds` | Numérica discreta | Conteo total de comentarios públicos. | 0 a 905,925 (813 ceros) |
| `tasa_likes` | `03_analisis_exploratorio.R` | Numérica continua | `tasa_likes = likes / views` (si `views > 0`; si no, `NA`). | Mide aprobación relativa al alcance. |
| `tasa_comentarios` | `03_analisis_exploratorio.R` | Numérica continua | `tasa_comentarios = comment_count / views` (si `views > 0`; si no, `NA`). | Mide participación conversacional relativa. |
| `tasa_interaccion` *(por estandarizar en modelado)* | Pendiente de unificar en `04_modelado.R` | Numérica continua | `tasa_interaccion = (likes + comment_count) / views` *(o incluir `dislikes` si se define interacción total)*. | Debe definirse con el mismo criterio en EDA y modelado. |

> **Transformación logarítmica:** Dado el fuerte sesgo positivo de `views` y de las tasas de interacción, en el análisis exploratorio y modelado lineal se emplea escala logarítmica (`log10(views)` o `log1p(x)` para tasas con ceros).

---

## 4. Variables Identificadoras, Temporales y de Control
Almacenadas en `data/processed/02_limpio.rds`.

| Variable | Tipo | Descripción y uso analítico |
| :--- | :--- | :--- |
| `video_id` | `character` | Identificador único de 11 caracteres de YouTube. Llave primaria para unir `02_limpio.rds` con `02_caracteristicas_titulos.rds`. |
| `title` | `character` | Título original del video (con reparación UTF-8). |
| `channel_title` | `character` | Nombre del canal creador del video. |
| `category_id` | `numeric` | Código numérico de categoría de YouTube. |
| `categoria` | `character` | Nombre de la categoría mapeado desde `MX_category_id.json`. Los 252 registros con `category_id == 29` sin etiqueta en el JSON se imputaron explícitamente como `"Nonprofits & Activism"`. |
| `trending_date` | `Date` | Fecha en que el video alcanzó su pico de vistas en tendencias (convertida desde formato `"%y.%d.%m"`). |
| `publish_time` | `POSIXct` | Fecha y hora de publicación del video. |
| `dias_tendencia` | `integer` | Número de días que un mismo `video_id` apareció en el listado de tendencias antes de la deduplicación (rango: 1 a 4 días). |

---

## 5. Reglas de Depuración y Limitaciones de Medición
1. **Registros corruptos:** Se eliminaron 516 filas cuyo `video_id` presentaba corrupción de formato (`#NAME?` o longitud distinta de 11 caracteres).
2. **Duplicados por días sucesivos:** En `02_limpio.rds` se consolidó cada `video_id` en una sola fila (pico de `views`), registrando su permanencia en `dias_tendencia`. Para el experimento de sensibilidad sobre videos repetidos se debe contrastar contra `01_crudo_unido.rds`.
3. **Ceros en interacciones:** Al descartar las columnas `comments_disabled` y `ratings_disabled` durante la limpieza, los ceros en `likes` (n = 554) y `comment_count` (n = 813) mezclan ausencia real de interacción con funciones deshabilitadas por el canal.
4. **Cálculo de `pct_mayusculas`:** Al usar `caracteres_sin_espacios` como denominador en lugar de `num_letras`, los títulos con muchos números, signos o emojis reportan un porcentaje menor de mayúsculas aunque todas sus letras estén en mayúscula.
