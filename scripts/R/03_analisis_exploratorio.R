# ============================================================
# PROYECTO: TITULOS Y POPULARIDAD DE VIDEOS
# Analisis EXploratorio (EDA) de los datos limpios y caracteristicas de los titulos
#================================================

# 0. Paquetes -------------------------------------------------
paquetes <- c("tidyverse", "scales")
faltantes <- paquetes[!vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltantes) > 0) {
  stop("Faltan paquetes: ", paste(faltantes, collapse = ", "),
       ". Instálalos con install.packages().")
}
library(tidyverse)
library(scales)

# 1. Carga y validacion de insumos -----------------------------
ruta_limpio <- "data/processed/02_limpio.rds"
ruta_caract <- "data/processed/02_caracteristicas_titulos.rds"
if (!file.exists(ruta_limpio)) stop("No se encontró: ", ruta_limpio)
if (!file.exists(ruta_caract)) stop("No se encontró: ", ruta_caract)

datos_limpios <- readRDS(ruta_limpio)
caracteristicas <- readRDS(ruta_caract)

columnas_limpio <- c("video_id", "trending_date", "title", "channel_title",
  "category_id", "publish_time", "views", "likes", "dislikes",
  "comment_count", "categoria", "dias_tendencia")
columnas_caract <- c("video_id", "title", "usa_exclamacion", "usa_interrogacion",
  "usa_separadores", "usa_emojis", "usa_hashtags", "num_palabras",
  "num_letras", "incluye_numeros", "num_mayusculas",
  "caracteres_sin_espacios", "pct_mayusculas", "pct_letras")

faltan_limpio <- setdiff(columnas_limpio, names(datos_limpios))
faltan_caract <- setdiff(columnas_caract, names(caracteristicas))
if (length(faltan_limpio) > 0) stop("Columnas faltantes en 02_limpio.rds: ", paste(faltan_limpio, collapse = ", "))
if (length(faltan_caract) > 0) stop("Columnas faltantes en 02_caracteristicas_titulos.rds: ", paste(faltan_caract, collapse = ", "))
if (anyDuplicated(caracteristicas$video_id) > 0) stop("Hay video_id duplicados en la tabla de características.")

cat("Filas en datos limpios:", nrow(datos_limpios), "\n")
cat("Filas en características:", nrow(caracteristicas), "\n")

# 2. Union por video_id ----------------------------------------
# 'title' está en ambos archivos; conservamos el título de 02_limpio.rds.
datos_eda <- datos_limpios |>
  left_join(caracteristicas |> select(-title), by = "video_id")

if (nrow(datos_eda) != nrow(datos_limpios)) stop("La unión modificó el número de filas.")
if (any(is.na(datos_eda$num_palabras))) warning("Hay videos sin coincidencia en la tabla de características.")

# Longitud contando espacios: se calcula desde title. No confundir con
# caracteres_sin_espacios, que ya viene en la tabla de características.
datos_eda <- datos_eda |>
  mutate(
    longitud_titulo = nchar(title, type = "chars"),
    tasa_likes = if_else(!is.na(views) & views > 0, likes / views, NA_real_),
    tasa_comentarios = if_else(!is.na(views) & views > 0, comment_count / views, NA_real_)
  )

cat("Registros para el EDA:", nrow(datos_eda), "\n")
cat("Videos sin características asociadas:", sum(is.na(datos_eda$num_palabras)), "\n\n")

# 3. Revision inicial ------------------------------------------
cat("----- ESTRUCTURA DE LOS DATOS -----\n")
glimpse(datos_eda)

faltantes_por_variable <- datos_eda |>
  summarise(across(everything(), ~ sum(is.na(.x)))) |>
  pivot_longer(everything(), names_to = "variable", values_to = "faltantes") |>
  arrange(desc(faltantes))
cat("\n----- VALORES FALTANTES -----\n")
print(faltantes_por_variable)

# 4. Tablas descriptivas ---------------------------------------
resumen_general <- datos_eda |>
  summarise(
    n_registros = n(), n_videos = n_distinct(video_id),
    vistas_mediana = median(views, na.rm = TRUE),
    vistas_media = mean(views, na.rm = TRUE),
    vistas_ric = IQR(views, na.rm = TRUE),
    vistas_maximas = max(views, na.rm = TRUE),
    likes_mediana = median(likes, na.rm = TRUE),
    dislikes_mediana = median(dislikes, na.rm = TRUE),
    comentarios_mediana = median(comment_count, na.rm = TRUE),
    tasa_likes_mediana = median(tasa_likes, na.rm = TRUE),
    tasa_comentarios_mediana = median(tasa_comentarios, na.rm = TRUE),
    dias_tendencia_mediana = median(dias_tendencia, na.rm = TRUE),
    longitud_titulo_mediana = median(longitud_titulo, na.rm = TRUE),
    palabras_mediana = median(num_palabras, na.rm = TRUE),
    pct_mayusculas_mediana = median(pct_mayusculas, na.rm = TRUE)
  )

resumen_categorias <- datos_eda |>
  group_by(categoria) |>
  summarise(
    n_videos = n_distinct(video_id),
    porcentaje_registros = round(n() / nrow(datos_eda) * 100, 2),
    vistas_mediana = median(views, na.rm = TRUE),
    vistas_ric = IQR(views, na.rm = TRUE),
    dias_tendencia_mediana = median(dias_tendencia, na.rm = TRUE),
    .groups = "drop"
  ) |>
  arrange(desc(n_videos))

rasgos_titulo <- c("usa_exclamacion", "usa_interrogacion", "incluye_numeros",
                   "usa_separadores", "usa_emojis", "usa_hashtags")
resumen_rasgos_titulo <- datos_eda |>
  select(video_id, views, all_of(rasgos_titulo)) |>
  pivot_longer(all_of(rasgos_titulo), names_to = "rasgo", values_to = "presente") |>
  filter(!is.na(presente)) |>
  group_by(rasgo, presente) |>
  summarise(n_videos = n_distinct(video_id),
            vistas_mediana = median(views, na.rm = TRUE),
            vistas_ric = IQR(views, na.rm = TRUE), .groups = "drop")

variables_cor <- datos_eda |>
  select(views, likes, dislikes, comment_count, dias_tendencia,
         longitud_titulo, caracteres_sin_espacios, num_palabras,
         num_letras, num_mayusculas, pct_mayusculas, pct_letras,
         tasa_likes, tasa_comentarios) |>
  select(where(is.numeric))
matriz_spearman <- cor(variables_cor, method = "spearman", use = "pairwise.complete.obs")

top_10_vistas <- datos_eda |>
  arrange(desc(views)) |>
  select(video_id, title, channel_title, categoria, views, likes, comment_count, dias_tendencia) |>
  slice_head(n = 10)

# 5. Visualizaciones -------------------------------------------
dir.create("reporte/figuras", recursive = TRUE, showWarnings = FALSE)

# 5.1 Distribución de vistas
g1 <- ggplot(datos_eda, aes(x = views)) +
  geom_histogram(bins = 40, fill = "#2C3E50", color = "white") +
  scale_x_continuous(trans = "log1p", labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Distribución de visualizaciones por video", subtitle = "Eje horizontal en escala logarítmica", x = "Visualizaciones", y = "Número de registros") +
  theme_minimal()
ggsave("reporte/figuras/01_distribucion_vistas.png", g1, width = 8, height = 5, dpi = 300)

# 5.2 Likes, dislikes y comentarios
g2 <- datos_eda |>
  select(Likes = likes, Dislikes = dislikes, Comentarios = comment_count) |>
  pivot_longer(everything(), names_to = "metrica", values_to = "cantidad") |>
  ggplot(aes(x = cantidad)) +
  geom_histogram(bins = 40, fill = "#34495E", color = "white") +
  scale_x_continuous(trans = "log1p", labels = label_number(scale_cut = cut_short_scale())) +
  facet_wrap(~ metrica, scales = "free") +
  labs(title = "Distribución de las métricas de interacción", x = "Cantidad (escala logarítmica)", y = "Número de registros") +
  theme_minimal()
ggsave("reporte/figuras/02_distribucion_interacciones.png", g2, width = 9, height = 4.5, dpi = 300)

# 5.3 Longitud de títulos (incluyendo espacios)
g3 <- ggplot(datos_eda, aes(x = longitud_titulo)) +
  geom_histogram(bins = 40, fill = "#1F618D", color = "white") +
  labs(title = "Distribución de la longitud de los títulos", x = "Caracteres del título (incluye espacios)", y = "Número de registros") +
  theme_minimal()
ggsave("reporte/figuras/03_distribucion_longitud.png", g3, width = 8, height = 5, dpi = 300)

# 5.4 Vistas según rasgos del título
etiquetas_rasgos <- c(usa_exclamacion = "Signos de exclamación",
  usa_interrogacion = "Signos de interrogación", incluye_numeros = "Incluye números",
  usa_separadores = "Usa separadores", usa_emojis = "Usa emojis", usa_hashtags = "Usa hashtags")
g4 <- datos_eda |>
  select(views, all_of(rasgos_titulo)) |>
  pivot_longer(all_of(rasgos_titulo), names_to = "rasgo", values_to = "presente") |>
  filter(!is.na(presente)) |>
  mutate(rasgo = recode(rasgo, !!!etiquetas_rasgos), presente = if_else(presente, "Sí", "No")) |>
  ggplot(aes(x = presente, y = views, fill = presente)) +
  geom_boxplot(outlier.alpha = 0.12, show.legend = FALSE) +
  scale_y_continuous(trans = "log1p", labels = label_number(scale_cut = cut_short_scale())) +
  facet_wrap(~ rasgo, ncol = 3) +
  labs(title = "Visualizaciones según características del título", x = "Presencia de la característica", y = "Visualizaciones (escala logarítmica)") +
  theme_minimal()
ggsave("reporte/figuras/04_vistas_por_rasgos_titulo.png", g4, width = 10, height = 6, dpi = 300)

# 5.5 Longitud del título frente a vistas
g5 <- ggplot(datos_eda, aes(x = longitud_titulo, y = views)) +
  geom_point(alpha = 0.15, color = "#5D6D7E") +
  geom_smooth(method = "loess", se = TRUE, color = "#C0392B") +
  scale_y_continuous(trans = "log1p", labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Longitud del título y visualizaciones", x = "Longitud del título (caracteres, con espacios)", y = "Visualizaciones (escala logarítmica)") +
  theme_minimal()
ggsave("reporte/figuras/05_longitud_vs_vistas.png", g5, width = 8, height = 5, dpi = 300)

# 5.6 Porcentaje de mayúsculas frente a vistas
g6 <- ggplot(datos_eda, aes(x = pct_mayusculas, y = views)) +
  geom_point(alpha = 0.15, color = "#5D6D7E") +
  geom_smooth(method = "loess", se = TRUE, color = "#D35400") +
  scale_y_continuous(trans = "log1p", labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Porcentaje de mayúsculas y visualizaciones", x = "Porcentaje de mayúsculas", y = "Visualizaciones (escala logarítmica)") +
  theme_minimal()
ggsave("reporte/figuras/06_mayusculas_vs_vistas.png", g6, width = 8, height = 5, dpi = 300)

# 5.7 Vistas por las 10 categorías más frecuentes
top_10_categorias <- resumen_categorias |> slice_max(n_videos, n = 10, with_ties = FALSE)
g7 <- datos_eda |>
  semi_join(top_10_categorias, by = "categoria") |>
  ggplot(aes(x = reorder(categoria, views, FUN = median, na.rm = TRUE), y = views)) +
  geom_boxplot(fill = "#5499C7", outlier.alpha = 0.12) +
  scale_y_continuous(trans = "log1p", labels = label_number(scale_cut = cut_short_scale())) +
  coord_flip() +
  labs(title = "Visualizaciones en las 10 categorías más frecuentes", x = NULL, y = "Visualizaciones (escala logarítmica)") +
  theme_minimal()
ggsave("reporte/figuras/07_vistas_por_categoria.png", g7, width = 9, height = 5.5, dpi = 300)

# 5.8 Mapa de calor de correlaciones de Spearman
datos_cor_largos <- as.data.frame(matriz_spearman) |>
  rownames_to_column("variable_1") |>
  pivot_longer(-variable_1, names_to = "variable_2", values_to = "rho")
g8 <- ggplot(datos_cor_largos, aes(x = variable_1, y = variable_2, fill = rho)) +
  geom_tile(color = "white") +
  geom_text(aes(label = round(rho, 2)), size = 2.7) +
  scale_fill_gradient2(low = "#2471A3", mid = "white", high = "#C0392B", limits = c(-1, 1)) +
  labs(title = "Correlaciones de Spearman entre variables", x = NULL, y = NULL, fill = "Rho") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave("reporte/figuras/08_heatmap_spearman.png", g8, width = 10, height = 8, dpi = 300)

# 6. Guardar tablas para el reporte Quarto ---------------------
tablas_eda <- list(
  resumen_general = resumen_general,
  faltantes_por_variable = faltantes_por_variable,
  resumen_categorias = resumen_categorias,
  resumen_rasgos_titulo = resumen_rasgos_titulo,
  matriz_spearman = matriz_spearman,
  top_10_vistas = top_10_vistas
)
write_rds(tablas_eda, "data/processed/03_tablas_eda.rds")

cat("\nEDA terminado.\n")
cat("Tablas: data/processed/03_tablas_eda.rds\n")
cat("Figuras: reporte/figuras/\n")
