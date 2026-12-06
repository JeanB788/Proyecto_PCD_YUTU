
# ============================================================
# PROYECTO P7: TITULOS Y POPULARIDAD DE VIDEOS
# ETAPA 03: ANALISIS EXPLORATORIO CON MUESTRA ESTADISTICA
# ============================================================

library(tidyverse)
library(scales)

# ============================================================
# 1. CARGA DE DATOS PROCESADOS
# ============================================================

ruta_limpio <- "data/processed/02_limpio.rds"
ruta_caract <- "data/processed/02_caracteristicas_titulos.rds"

stopifnot(
  file.exists(ruta_limpio),
  file.exists(ruta_caract)
)

datos_limpios <- readRDS(ruta_limpio)
caracteristicas <- readRDS(ruta_caract)

cat("Registros de datos limpios:", nrow(datos_limpios), "\n")
cat("Registros de caracteristicas:", nrow(caracteristicas), "\n")


# ============================================================
# 2. UNION DE LOS ARCHIVOS
# ============================================================

datos_eda <- datos_limpios |>
  left_join(
    caracteristicas |> select(-title),
    by = "video_id"
  )

if (nrow(datos_eda) != nrow(datos_limpios)) {
  stop("La union modifico el numero de filas.")
}

if (any(is.na(datos_eda$num_palabras))) {
  warning("Hay registros sin coincidencia en la tabla de caracteristicas.")
}

cat("Registros despues de la union:", nrow(datos_eda), "\n")


# ============================================================
# 3. CALCULO DEL TAMANO DE MUESTRA ESTADISTICA
# ============================================================

# Parametros:
# Nivel de confianza: 95%
# Margen de error: 5%
# Proporcion esperada: 50%
# Muestreo aleatorio simple para poblacion finita

set.seed(123)

N <- nrow(datos_eda)
Z <- 1.96
p <- 0.50
q <- 1 - p
e <- 0.05

n <- ceiling(
  (N * Z^2 * p * q) /
    ((e^2 * (N - 1)) + (Z^2 * p * q))
)

muestra_eda <- datos_eda |>
  slice_sample(n = n)

cat("\n")
cat("========== MUESTREO ESTADISTICO ==========\n")
cat("Poblacion:", N, "\n")
cat("Nivel de confianza: 95%\n")
cat("Margen de error: 5%\n")
cat("Tamano de muestra:", nrow(muestra_eda), "\n")
cat("==========================================\n\n")

# Guardar la muestra para reutilizarla en etapas posteriores

dir.create(
  "data/processed",
  recursive = TRUE,
  showWarnings = FALSE
)

saveRDS(
  muestra_eda,
  "data/processed/03_muestra_eda.rds"
)


# ============================================================
# 4. CONSTRUCCION DE VARIABLES AUXILIARES
# ============================================================

# Todos los analisis posteriores utilizan muestra_eda.

muestra_eda <- muestra_eda |>
  mutate(
    longitud_titulo = nchar(title, type = "chars"),

    tasa_likes = if_else(
      views > 0,
      likes / views,
      NA_real_
    ),

    tasa_comentarios = if_else(
      views > 0,
      comment_count / views,
      NA_real_
    ),

    usa_mayusculas_50 = pct_mayusculas >= 50
  )

cat("Variables auxiliares calculadas sobre la muestra.\n")


# ============================================================
# 5. ESTADISTICA DESCRIPTIVA
# ============================================================

# 5.1 Resumen numerico general

resumen_general <- muestra_eda |>
  summarise(
    n_registros = n(),

    vistas_media = mean(views, na.rm = TRUE),
    vistas_mediana = median(views, na.rm = TRUE),
    vistas_ric = IQR(views, na.rm = TRUE),
    vistas_max = max(views, na.rm = TRUE),

    likes_mediana = median(likes, na.rm = TRUE),
    dislikes_mediana = median(dislikes, na.rm = TRUE),
    comentarios_mediana = median(comment_count, na.rm = TRUE),

    tasa_likes_mediana = median(tasa_likes, na.rm = TRUE),
    tasa_comentarios_mediana = median(tasa_comentarios, na.rm = TRUE),

    dias_tendencia_mediana = median(dias_tendencia, na.rm = TRUE),

    longitud_mediana = median(longitud_titulo, na.rm = TRUE),
    palabras_mediana = median(num_palabras, na.rm = TRUE),

    pct_mayus_mediana = median(pct_mayusculas, na.rm = TRUE)
  )


# 5.2 Resumen por categoria

resumen_categorias <- muestra_eda |>
  group_by(categoria) |>
  summarise(
    n_registros = n(),

    pct_total = round(
      n() / nrow(muestra_eda) * 100,
      2
    ),

    vistas_mediana = median(views, na.rm = TRUE),
    vistas_ric = IQR(views, na.rm = TRUE),

    likes_mediana = median(likes, na.rm = TRUE),
    comentarios_mediana = median(comment_count, na.rm = TRUE),

    dias_mediana = median(dias_tendencia, na.rm = TRUE),

    .groups = "drop"
  ) |>
  arrange(desc(n_registros))


# 5.3 Resumen por rasgos tipograficos

resumen_rasgos_binarios <- muestra_eda |>
  select(
    video_id,
    views,
    tasa_likes,
    tasa_comentarios,
    dias_tendencia,
    usa_exclamacion,
    usa_interrogacion,
    incluye_numeros,
    usa_separadores,
    usa_emojis,
    usa_hashtags
  ) |>
  pivot_longer(
    cols = c(
      usa_exclamacion,
      usa_interrogacion,
      incluye_numeros,
      usa_separadores,
      usa_emojis,
      usa_hashtags
    ),
    names_to = "rasgo",
    values_to = "presente"
  ) |>
  group_by(rasgo, presente) |>
  summarise(
    n_registros = n(),

    pct_registros = round(
      n() / nrow(muestra_eda) * 100,
      2
    ),

    vistas_mediana = median(views, na.rm = TRUE),
    vistas_ric = IQR(views, na.rm = TRUE),

    tasa_likes_mediana = median(tasa_likes, na.rm = TRUE),
    tasa_comentarios_mediana = median(tasa_comentarios, na.rm = TRUE),

    dias_mediana = median(dias_tendencia, na.rm = TRUE),

    .groups = "drop"
  )


# 5.4 Matriz de correlacion de Spearman

vars_correlacion <- muestra_eda |>
  select(
    views,
    likes,
    dislikes,
    comment_count,
    dias_tendencia,
    longitud_titulo,
    num_palabras,
    caracteres_sin_espacios,
    pct_mayusculas,
    pct_letras,
    tasa_likes,
    tasa_comentarios
  )

matriz_spearman <- cor(
  vars_correlacion,
  method = "spearman",
  use = "pairwise.complete.obs"
)


# 5.5 Diez registros con mas visualizaciones dentro de la muestra

top_10_vistas <- muestra_eda |>
  arrange(desc(views)) |>
  select(
    video_id,
    title,
    channel_title,
    categoria,
    views,
    likes,
    comment_count,
    dias_tendencia
  ) |>
  slice_head(n = 10)


# ============================================================
# 6. GENERACION DE GRAFICAS
# ============================================================

dir.create(
  "reporte/figuras",
  recursive = TRUE,
  showWarnings = FALSE
)


# 6.1 Distribucion de visualizaciones

g1_vistas <- ggplot(
  muestra_eda,
  aes(x = views)
) +
  geom_histogram(
    bins = 40,
    fill = "#2C3E50",
    color = "white"
  ) +
  scale_x_continuous(
    trans = "log1p",
    labels = label_number(
      scale_cut = cut_short_scale()
    )
  ) +
  labs(
    title = "Distribucion de visualizaciones",
    subtitle = "Muestra estadistica; eje log(1 + vistas)",
    x = "Visualizaciones",
    y = "Numero de registros"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/01_distribucion_vistas.png",
  g1_vistas,
  width = 8,
  height = 5,
  dpi = 300
)


# 6.2 Distribucion de likes, dislikes y comentarios

g2_interacciones <- muestra_eda |>
  select(
    Likes = likes,
    Dislikes = dislikes,
    Comentarios = comment_count
  ) |>
  pivot_longer(
    everything(),
    names_to = "metrica",
    values_to = "cantidad"
  ) |>
  ggplot(aes(x = cantidad)) +
  geom_histogram(
    bins = 40,
    fill = "#34495E",
    color = "white"
  ) +
  scale_x_continuous(
    trans = "log1p",
    labels = label_number(
      scale_cut = cut_short_scale()
    )
  ) +
  facet_wrap(
    ~ metrica,
    scales = "free"
  ) +
  labs(
    title = "Distribucion de las metricas de interaccion",
    subtitle = "Escala log(1 + cantidad)",
    x = "Cantidad",
    y = "Numero de registros"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/02_distribucion_interacciones.png",
  g2_interacciones,
  width = 9,
  height = 4.5,
  dpi = 300
)


# 6.3 Distribucion de longitud de titulos

g3_longitud <- ggplot(
  muestra_eda,
  aes(x = longitud_titulo)
) +
  geom_histogram(
    bins = 40,
    fill = "#1F618D",
    color = "white"
  ) +
  geom_vline(
    xintercept = 100,
    linetype = "dashed",
    color = "#C0392B"
  ) +
  labs(
    title = "Distribucion de la longitud de los titulos",
    subtitle = "Linea punteada: referencia de 100 caracteres",
    x = "Longitud del titulo (caracteres)",
    y = "Numero de registros"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/03_distribucion_longitud.png",
  g3_longitud,
  width = 8,
  height = 5,
  dpi = 300
)


# 6.4 Visualizaciones por rasgos tipograficos

etiquetas_rasgos <- c(
  usa_exclamacion = "Signos de exclamacion",
  usa_interrogacion = "Signos de interrogacion",
  incluye_numeros = "Incluye numeros",
  usa_separadores = "Usa separadores",
  usa_emojis = "Usa emojis",
  usa_hashtags = "Usa hashtags"
)

g4_rasgos <- muestra_eda |>
  select(
    views,
    all_of(names(etiquetas_rasgos))
  ) |>
  pivot_longer(
    -views,
    names_to = "rasgo",
    values_to = "presente"
  ) |>
  mutate(
    rasgo = recode(
      rasgo,
      !!!etiquetas_rasgos
    ),
    presente = if_else(
      presente,
      "Si",
      "No"
    )
  ) |>
  ggplot(
    aes(
      x = presente,
      y = views,
      fill = presente
    )
  ) +
  geom_boxplot(
    outlier.alpha = 0.15,
    show.legend = FALSE
  ) +
  scale_y_continuous(
    trans = "log1p",
    labels = label_number(
      scale_cut = cut_short_scale()
    )
  ) +
  scale_fill_manual(
    values = c(
      "No" = "#BDC3C7",
      "Si" = "#2980B9"
    )
  ) +
  facet_wrap(
    ~ rasgo,
    ncol = 3
  ) +
  labs(
    title = "Visualizaciones segun rasgos del titulo",
    x = "Presencia del rasgo",
    y = "Visualizaciones (escala logaritmica)"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/04_vistas_por_rasgos_titulo.png",
  g4_rasgos,
  width = 9.5,
  height = 6,
  dpi = 300
)


# 6.5 Longitud del titulo frente a visualizaciones

g5_longitud_vistas <- ggplot(
  muestra_eda,
  aes(
    x = longitud_titulo,
    y = views
  )
) +
  geom_point(
    alpha = 0.25,
    color = "#5D6D7E"
  ) +
  geom_smooth(
    method = "loess",
    se = TRUE,
    color = "#C0392B"
  ) +
  scale_y_continuous(
    trans = "log1p",
    labels = label_number(
      scale_cut = cut_short_scale()
    )
  ) +
  labs(
    title = "Longitud del titulo y visualizaciones",
    x = "Longitud del titulo (caracteres)",
    y = "Visualizaciones (escala logaritmica)"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/05_longitud_vs_vistas.png",
  g5_longitud_vistas,
  width = 8,
  height = 5,
  dpi = 300
)


# 6.6 Porcentaje de mayusculas frente a visualizaciones

g6_mayusculas_vistas <- ggplot(
  muestra_eda,
  aes(
    x = pct_mayusculas,
    y = views
  )
) +
  geom_point(
    alpha = 0.25,
    color = "#5D6D7E"
  ) +
  geom_smooth(
    method = "loess",
    se = TRUE,
    color = "#D35400"
  ) +
  scale_y_continuous(
    trans = "log1p",
    labels = label_number(
      scale_cut = cut_short_scale()
    )
  ) +
  labs(
    title = "Mayusculas y visualizaciones",
    x = "Porcentaje de mayusculas",
    y = "Visualizaciones (escala logaritmica)"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/06_mayusculas_vs_vistas.png",
  g6_mayusculas_vistas,
  width = 8,
  height = 5,
  dpi = 300
)


# 6.7 Visualizaciones por categoria

top_10_cat <- resumen_categorias |>
  slice_head(n = 10)

g7_categorias <- muestra_eda |>
  semi_join(
    top_10_cat,
    by = "categoria"
  ) |>
  ggplot(
    aes(
      x = reorder(
        categoria,
        views,
        FUN = median,
        na.rm = TRUE
      ),
      y = views
    )
  ) +
  geom_boxplot(
    fill = "#5499C7",
    outlier.alpha = 0.15
  ) +
  scale_y_continuous(
    trans = "log1p",
    labels = label_number(
      scale_cut = cut_short_scale()
    )
  ) +
  coord_flip() +
  labs(
    title = "Visualizaciones en las 10 categorias mas frecuentes",
    x = NULL,
    y = "Visualizaciones (escala logaritmica)"
  ) +
  theme_minimal()

ggsave(
  "reporte/figuras/07_vistas_por_categoria.png",
  g7_categorias,
  width = 9,
  height = 5.5,
  dpi = 300
)


# 6.8 Mapa de calor de correlaciones de Spearman

g8_spearman <- matriz_spearman |>
  as.data.frame() |>
  rownames_to_column("var1") |>
  pivot_longer(
    -var1,
    names_to = "var2",
    values_to = "rho"
  ) |>
  ggplot(
    aes(
      x = var1,
      y = var2,
      fill = rho
    )
  ) +
  geom_tile(
    color = "white"
  ) +
  geom_text(
    aes(label = round(rho, 2)),
    size = 3
  ) +
  scale_fill_gradient2(
    low = "#2471A3",
    mid = "white",
    high = "#C0392B",
    limits = c(-1, 1)
  ) +
  labs(
    title = "Matriz de correlacion de Spearman",
    x = NULL,
    y = NULL,
    fill = "Rho"
  ) +
  theme_minimal() +
  theme(
    axis.text.x = element_text(
      angle = 35,
      hjust = 1
    )
  )

ggsave(
  "reporte/figuras/08_heatmap_spearman.png",
  g8_spearman,
  width = 9,
  height = 7,
  dpi = 300
)



# 7. Guardamos los resultados obtenidos 

tablas_eda <- list(
  resumen_general = resumen_general,
  resumen_categorias = resumen_categorias,
  resumen_rasgos_binarios = resumen_rasgos_binarios,
  matriz_spearman = matriz_spearman,
  top_10_vistas = top_10_vistas
)

saveRDS(
  tablas_eda,
  "data/processed/03_tablas_eda.rds"
)

# 8. Mostramos un mensaje final para la confirmacion de que todo salio correctamente 

cat("\n")
cat("============================================\n")
cat("ETAPA 03 TERMINADA CORRECTAMENTE\n")
cat("============================================\n")
cat("Poblacion:", N, "\n")
cat("Muestra analizada:", nrow(muestra_eda), "\n")
cat("Tablas: data/processed/03_tablas_eda.rds\n")
cat("Muestra: data/processed/03_muestra_eda.rds\n")
cat("Figuras: reporte/figuras/\n")
cat("Total de figuras generadas: 8\n")
cat("============================================\n")
