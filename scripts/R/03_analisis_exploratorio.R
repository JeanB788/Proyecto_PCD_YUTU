title: "EDA — Proyecto P7"
subtitle: "Títulos y popularidad de videos en tendencia en YouTube (México)"
author: "Equipo P7 — Medios digitales"
date: today
lang: es
format:
  html:
    toc: true
    toc-depth: 3
    number-sections: true
    code-fold: true
    embed-resources: true
  pdf:
    toc: true
    number-sections: true
    colorlinks: true
    geometry:
      - margin=2.5cm
execute:
  echo: true
  warning: false
  message: false
---

# Objetivo del análisis exploratorio

El análisis exploratorio de datos (EDA) permite conocer la estructura, calidad, distribución y relaciones iniciales del conjunto de datos antes de aplicar pruebas estadísticas. En este proyecto se examinan videos de YouTube que aparecieron en tendencias en México.

Se estudiarán tres características de los títulos: longitud, proporción de letras mayúsculas y presencia de signos de exclamación. Estas características se compararán con medidas de popularidad e interacción: visualizaciones, likes, dislikes y comentarios.

El análisis es descriptivo y exploratorio. Las asociaciones encontradas no demostrarán que una característica del título cause mayor popularidad.

# 1. Preparación del entorno

```{r}
#| label: paquetes

paquetes <- c("tidyverse", "lubridate", "stringr", "scales")

faltan <- paquetes[!paquetes %in% rownames(installed.packages())]
if (length(faltan) > 0) {
  install.packages(faltan, repos = "https://cloud.r-project.org")
}

library(tidyverse)
library(lubridate)
library(stringr)
library(scales)
```

# 2. Importación de datos

Este documento supone que está guardado en la carpeta `reporte/` y que el archivo `MXvideos.csv` está dentro de `data/`.

```{r}
#| label: importar-datos

ruta_datos <- "../data/MXvideos.csv"

if (!file.exists(ruta_datos)) {
  stop("No se encontró MXvideos.csv. Verifica que esté en la carpeta data/ y que este QMD esté en reporte/.")
}

videos_original <- readr::read_csv(
  ruta_datos,
  locale = readr::locale(encoding = "Windows-1252"),
  show_col_types = FALSE
)

# Comprobamos que estén las variables necesarias para el proyecto.
columnas_necesarias <- c(
  "video_id", "trending_date", "title", "category_id",
  "views", "likes", "dislikes", "comment_count"
)

columnas_ausentes <- setdiff(columnas_necesarias, names(videos_original))
if (length(columnas_ausentes) > 0) {
  stop(paste("Faltan estas columnas en el CSV:", paste(columnas_ausentes, collapse = ", ")))
}

# Dimensiones y estructura
cat("Filas:", nrow(videos_original), "\n")
cat("Columnas:", ncol(videos_original), "\n")
glimpse(videos_original)
```

# 3. Calidad y comprensión de los datos

## 3.1 Valores faltantes

```{r}
#| label: valores-faltantes

faltantes <- videos_original |>
  summarise(across(everything(), ~ sum(is.na(.x)))) |>
  pivot_longer(
    cols = everything(),
    names_to = "variable",
    values_to = "cantidad_faltantes"
  ) |>
  mutate(porcentaje = 100 * cantidad_faltantes / nrow(videos_original)) |>
  arrange(desc(cantidad_faltantes))

faltantes
```

```{r}
#| label: grafica-faltantes

ggplot(
  faltantes |> filter(cantidad_faltantes > 0),
  aes(x = reorder(variable, cantidad_faltantes), y = cantidad_faltantes)
) +
  geom_col() +
  coord_flip() +
  labs(
    title = "Valores faltantes por variable",
    x = "Variable",
    y = "Cantidad de valores faltantes"
  ) +
  theme_minimal()
```

## 3.2 Registros repetidos

Un mismo video puede aparecer en distintas fechas de tendencia. Primero contamos las repeticiones; no eliminamos filas sin documentar la decisión.

```{r}
#| label: registros-repetidos

resumen_repetidos <- videos_original |>
  summarise(
    registros = n(),
    videos_identificados = n_distinct(video_id),
    registros_sobrantes = registros - videos_identificados
  )

resumen_repetidos
```

## 3.3 Preparación de una observación por video

Para las comparaciones principales conservamos la primera aparición registrada de cada `video_id`. Se mantiene `videos_original` para cualquier descripción temporal posterior.

```{r}
#| label: preparar-videos

videos <- videos_original |>
  mutate(
    fecha_tendencia = as.Date(trending_date, format = "%y.%d.%m"),
    publish_time = if ("publish_time" %in% names(videos_original)) {
      lubridate::ymd_hms(publish_time, quiet = TRUE)
    } else {
      as.POSIXct(NA)
    }
  ) |>
  arrange(video_id, fecha_tendencia) |>
  group_by(video_id) |>
  slice_head(n = 1) |>
  ungroup()

tibble(
  etapa = c("Registros originales", "Videos únicos para el análisis"),
  cantidad = c(nrow(videos_original), nrow(videos))
)
```

# 4. Construcción de variables

La longitud se mide en caracteres. La proporción de mayúsculas se calcula sobre las letras del título, sin contar espacios, números o signos. La tasa de interacción se define como `(likes + comment_count) / views`; los dislikes se describen por separado.

```{r}
#| label: crear-variables

videos <- videos |>
  mutate(
    titulo = replace_na(title, ""),
    longitud_titulo = str_length(titulo),
    total_letras = str_count(titulo, "[[:alpha:]]"),
    letras_mayusculas = str_count(titulo, "[A-ZÁÉÍÓÚÜÑ]"),
    proporcion_mayusculas = if_else(
      total_letras > 0,
      letras_mayusculas / total_letras,
      NA_real_
    ),
    cantidad_exclamaciones = str_count(titulo, fixed("!")),
    usa_exclamacion = cantidad_exclamaciones > 0,
    usa_mayusculas = proporcion_mayusculas >= 0.5,
    tasa_interaccion = if_else(
      views > 0,
      (likes + comment_count) / views,
      NA_real_
    )
  )

videos |>
  select(
    video_id, titulo, longitud_titulo, proporcion_mayusculas,
    cantidad_exclamaciones, views, likes, dislikes,
    comment_count, tasa_interaccion
  ) |>
  slice_head(n = 10)
```

# 5. Estadística descriptiva

Se presentan media, mediana, desviación estándar, mínimo y máximo. La mediana es especialmente útil cuando existen distribuciones asimétricas o valores extremos.

```{r}
#| label: resumen-numerico

videos |>
  summarise(
    videos = n(),
    vistas_media = mean(views, na.rm = TRUE),
    vistas_mediana = median(views, na.rm = TRUE),
    vistas_sd = sd(views, na.rm = TRUE),
    vistas_min = min(views, na.rm = TRUE),
    vistas_max = max(views, na.rm = TRUE),
    likes_mediana = median(likes, na.rm = TRUE),
    dislikes_mediana = median(dislikes, na.rm = TRUE),
    comentarios_mediana = median(comment_count, na.rm = TRUE),
    longitud_media = mean(longitud_titulo, na.rm = TRUE),
    longitud_mediana = median(longitud_titulo, na.rm = TRUE),
    interaccion_mediana = median(tasa_interaccion, na.rm = TRUE)
  )
```

# 6. Distribuciones de popularidad e interacción

## 6.1 Visualizaciones

```{r}
#| label: histograma-vistas

ggplot(videos, aes(x = views)) +
  geom_histogram(bins = 40) +
  scale_x_continuous(trans = "log1p", labels = label_number()) +
  labs(
    title = "Distribución de visualizaciones por video",
    subtitle = "Eje horizontal transformado con log(1 + visualizaciones)",
    x = "Visualizaciones (escala logarítmica)",
    y = "Número de videos"
  ) +
  theme_minimal()
```

## 6.2 Likes, dislikes y comentarios

```{r}
#| label: distribucion-interacciones

metricas_interaccion <- videos |>
  select(likes, dislikes, comment_count) |>
  pivot_longer(everything(), names_to = "metrica", values_to = "cantidad")

ggplot(metricas_interaccion, aes(x = cantidad)) +
  geom_histogram(bins = 40) +
  scale_x_continuous(trans = "log1p", labels = label_number()) +
  facet_wrap(~ metrica, scales = "free") +
  labs(
    title = "Distribución de las métricas de interacción",
    x = "Cantidad (escala logarítmica)",
    y = "Número de videos"
  ) +
  theme_minimal()
```

## 6.3 Tasa de interacción

```{r}
#| label: distribucion-tasa-interaccion

ggplot(videos |> filter(!is.na(tasa_interaccion)), aes(x = tasa_interaccion)) +
  geom_histogram(bins = 40) +
  scale_x_continuous(labels = label_percent()) +
  labs(
    title = "Distribución de la tasa de interacción",
    x = "(Likes + comentarios) / visualizaciones",
    y = "Número de videos"
  ) +
  theme_minimal()
```

# 7. Características de los títulos

## 7.1 Longitud de los títulos

```{r}
#| label: distribucion-longitud

ggplot(videos, aes(x = longitud_titulo)) +
  geom_histogram(bins = 40) +
  labs(
    title = "Distribución de la longitud de los títulos",
    x = "Longitud del título (caracteres)",
    y = "Número de videos"
  ) +
  theme_minimal()
```

## 7.2 Uso de mayúsculas

```{r}
#| label: uso-mayusculas

videos |>
  count(usa_mayusculas) |>
  mutate(grupo = if_else(usa_mayusculas, "50% o más de letras mayúsculas", "Menos de 50%")) |>
  ggplot(aes(x = grupo, y = n)) +
  geom_col() +
  labs(
    title = "Videos según el uso de mayúsculas en el título",
    x = "Clasificación del título",
    y = "Número de videos"
  ) +
  theme_minimal()
```

## 7.3 Signos de exclamación

```{r}
#| label: uso-exclamaciones

videos |>
  count(usa_exclamacion) |>
  mutate(grupo = if_else(usa_exclamacion, "Con exclamación", "Sin exclamación")) |>
  ggplot(aes(x = grupo, y = n)) +
  geom_col() +
  labs(
    title = "Videos según la presencia de signos de exclamación",
    x = "Título",
    y = "Número de videos"
  ) +
  theme_minimal()
```

# 8. Relación entre títulos y popularidad

## 8.1 Longitud del título y visualizaciones

```{r}
#| label: longitud-vistas

ggplot(videos, aes(x = longitud_titulo, y = views)) +
  geom_point(alpha = 0.25) +
  scale_y_continuous(trans = "log1p", labels = label_number()) +
  geom_smooth(method = "loess", se = TRUE) +
  labs(
    title = "Longitud del título y visualizaciones",
    x = "Longitud del título (caracteres)",
    y = "Visualizaciones (escala logarítmica)"
  ) +
  theme_minimal()
```

## 8.2 Mayúsculas y visualizaciones

```{r}
#| label: mayusculas-vistas

ggplot(videos, aes(x = usa_mayusculas, y = views)) +
  geom_boxplot(outlier.alpha = 0.2) +
  scale_y_continuous(trans = "log1p", labels = label_number()) +
  scale_x_discrete(labels = c("FALSE" = "Menos de 50%", "TRUE" = "50% o más")) +
  labs(
    title = "Visualizaciones según el uso de mayúsculas",
    x = "Uso de mayúsculas",
    y = "Visualizaciones (escala logarítmica)"
  ) +
  theme_minimal()
```

## 8.3 Exclamaciones y visualizaciones

```{r}
#| label: exclamaciones-vistas

ggplot(videos, aes(x = usa_exclamacion, y = views)) +
  geom_boxplot(outlier.alpha = 0.2) +
  scale_y_continuous(trans = "log1p", labels = label_number()) +
  scale_x_discrete(labels = c("FALSE" = "Sin exclamación", "TRUE" = "Con exclamación")) +
  labs(
    title = "Visualizaciones según la presencia de exclamaciones",
    x = "Signos de exclamación",
    y = "Visualizaciones (escala logarítmica)"
  ) +
  theme_minimal()
```

# 9. Exploración por categoría

`category_id` representa categorías mediante identificadores numéricos; por ello, se trata como variable categórica y no como una escala numérica.

```{r}
#| label: categorias-frecuentes

categorias <- videos |>
  count(category_id, sort = TRUE) |>
  slice_head(n = 10)

categorias
```

```{r}
#| label: vistas-categoria

videos |>
  semi_join(categorias, by = "category_id") |>
  mutate(category_id = as.factor(category_id)) |>
  ggplot(aes(x = reorder(category_id, views, FUN = median, na.rm = TRUE), y = views)) +
  geom_boxplot(outlier.alpha = 0.15) +
  scale_y_continuous(trans = "log1p", labels = label_number()) +
  coord_flip() +
  labs(
    title = "Visualizaciones en las diez categorías con más registros",
    x = "Identificador de categoría",
    y = "Visualizaciones (escala logarítmica)"
  ) +
  theme_minimal()
```

# 10. Correlación exploratoria

Se calcula la correlación de Spearman entre la longitud del título y las visualizaciones. Este coeficiente evalúa una asociación monotónica y no implica causalidad.

```{r}
#| label: correlacion-spearman

cor.test(
  videos$longitud_titulo,
  videos$views,
  method = "spearman",
  exact = FALSE
)
```

# 11. Resumen de hallazgos

Completar esta sección después de ejecutar el documento y revisar las tablas y gráficas. No se deben anticipar conclusiones sin observar los resultados.

- **Calidad de los datos:** describir los valores faltantes y los registros repetidos encontrados.
- **Popularidad:** comentar la forma de la distribución de visualizaciones y sus valores extremos.
- **Títulos:** describir la longitud, el uso de mayúsculas y la presencia de exclamaciones.
- **Asociaciones:** resumir lo observado entre características textuales y visualizaciones, sin afirmar causalidad.
- **Categorías:** señalar si se observan diferencias descriptivas entre categorías y considerar el tamaño de cada grupo.

# 12. Limitaciones

1. El conjunto contiene videos que llegaron a tendencias; no representa todos los videos publicados en YouTube.
2. El mismo video puede aparecer en varios días. Para el análisis principal se utiliza su primera aparición registrada.
3. La popularidad también puede depender del canal, tema, audiencia, duración, miniatura, momento de publicación y promoción.
4. Los datos corresponden al periodo histórico del conjunto (2017–2018) y no necesariamente describen el comportamiento actual de YouTube.
5. Las asociaciones observadas no demuestran que el título cause más visualizaciones.
6. `category_id` es un identificador categórico, no una variable ordinal.
