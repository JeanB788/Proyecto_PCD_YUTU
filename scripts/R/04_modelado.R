set.seed(2026)

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
  library(broom)
})

# ------------------------------------------------------------------------------
# 1. Carga y unión de datos limpios (Etapa 02)
# ------------------------------------------------------------------------------
ruta_limpio     <- "data/processed/02_limpio.rds"
ruta_titulos    <- "data/processed/02_caracteristicas_titulos.rds"
ruta_salida_rds <- "data/processed/04_resultados_modelos.rds"
dir_figuras     <- "reporte/Graficas/modelado"

stopifnot(file.exists(ruta_limpio), file.exists(ruta_titulos))

dir.create(dirname(ruta_salida_rds), recursive = TRUE, showWarnings = FALSE)
dir.create(dir_figuras, recursive = TRUE, showWarnings = FALSE)

df_limpio  <- readRDS(ruta_limpio)
df_titulos <- readRDS(ruta_titulos)

if ("title" %in% names(df_titulos) && "title" %in% names(df_limpio)) {
  df_titulos <- df_titulos %>% select(-title)
}

datos <- df_limpio %>%
  left_join(df_titulos, by = "video_id")

stopifnot(nrow(datos) == nrow(df_limpio), !anyDuplicated(datos$video_id))

# ------------------------------------------------------------------------------
# 2. Preparación de variables para las 3 hipótesis
# ------------------------------------------------------------------------------
if (!"longitud_total" %in% names(datos)) {
  if ("title" %in% names(datos)) {
    datos$longitud_total <- nchar(as.character(datos$title))
  } else if ("caracteres_sin_espacios" %in% names(datos)) {
    datos$longitud_total <- as.numeric(datos$caracteres_sin_espacios)
  } else {
    stop("No se encontró una columna para medir la longitud del título.")
  }
}

stopifnot(all(c("views", "longitud_total", "usa_exclamacion", "pct_mayusculas") %in% names(datos)))

# Normalizar pct_mayusculas a escala 0-100 si viene como proporción (0-1)
pct_mayus_100 <- if (max(datos$pct_mayusculas, na.rm = TRUE) <= 1) {
  as.numeric(datos$pct_mayusculas) * 100
} else {
  as.numeric(datos$pct_mayusculas)
}

datos <- datos %>%
  mutate(
    views = as.numeric(views),
    longitud_total = as.numeric(longitud_total),
    usa_exclamacion = as.integer(as.logical(usa_exclamacion)),
    grupo_exclamacion = factor(
      usa_exclamacion,
      levels = c(0L, 1L),
      labels = c("Sin exclamación", "Con exclamación")
    ),
    pct_mayusculas_100 = pct_mayus_100,
    grupo_mayusculas = cut(
      pct_mayusculas_100,
      breaks = c(-Inf, 15, 50, Inf),
      labels = c("Bajo (<15%)", "Moderado (15%-50%)", "Alto (>50%)"),
      right = FALSE
    )
  ) %>%
  filter(
    !is.na(views),
    !is.na(longitud_total),
    !is.na(grupo_exclamacion),
    !is.na(grupo_mayusculas)
  )

# ------------------------------------------------------------------------------
# 3. Contrastes de hipótesis (alfa = 0.05)
# ------------------------------------------------------------------------------
alfa <- 0.05

# --- Hipótesis 1: Longitud del título vs Visualizaciones (Spearman) ---
test_h1 <- suppressWarnings(
  cor.test(datos$longitud_total, datos$views, method = "spearman", exact = FALSE)
)
rho_h1 <- as.numeric(test_h1$estimate)
p_h1   <- test_h1$p.value

# --- Hipótesis 2: Signos de exclamación vs Visualizaciones (Mann-Whitney U) ---
views_sin <- datos$views[datos$usa_exclamacion == 0L]
views_con <- datos$views[datos$usa_exclamacion == 1L]
n0 <- length(views_sin)
n1 <- length(views_con)

test_h2 <- suppressWarnings(wilcox.test(views_con, views_sin, exact = FALSE))
u1_h2   <- as.numeric(test_h2$statistic)
p_h2    <- test_h2$p.value
# Correlación biserial de rangos como tamaño de efecto [-1, 1]
r_biserial_h2 <- 2 * u1_h2 / (n1 * n0) - 1

resumen_h2 <- datos %>%
  group_by(grupo_exclamacion) %>%
  summarise(
    n = n(),
    mediana_views = median(views),
    ric_views = IQR(views),
    media_views = mean(views),
    .groups = "drop"
  )

# --- Hipótesis 3: Uso de mayúsculas vs Visualizaciones (Kruskal-Wallis) ---
test_h3 <- kruskal.test(views ~ grupo_mayusculas, data = datos)
h_stat  <- as.numeric(test_h3$statistic)
p_h3    <- test_h3$p.value
k_grps  <- nlevels(datos$grupo_mayusculas)
n_total <- nrow(datos)
# Épsilon cuadrado como tamaño de efecto [0, 1]
eps2_h3 <- max(0, (h_stat - k_grps + 1) / (n_total - k_grps))

resumen_h3 <- datos %>%
  group_by(grupo_mayusculas) %>%
  summarise(
    n = n(),
    mediana_views = median(views),
    ric_views = IQR(views),
    media_views = mean(views),
    .groups = "drop"
  )

# Comparaciones por pares post-hoc para Hipótesis 3 (ajuste Benjamini-Hochberg)
posthoc_h3 <- suppressWarnings(
  pairwise.wilcox.test(
    datos$views,
    datos$grupo_mayusculas,
    p.adjust.method = "BH",
    exact = FALSE
  )
) %>%
  tidy() %>%
  mutate(significativo = p.value < alfa)

# ------------------------------------------------------------------------------
# 4. Tabla consolidada de decisión y guardado de resultados
# ------------------------------------------------------------------------------
tabla_decision <- data.frame(
  hipotesis = c(
    "H1: Longitud del título",
    "H2: Signos de exclamación",
    "H3: Uso de mayúsculas"
  ),
  prueba = c(
    "Correlación de Spearman",
    "U de Mann-Whitney",
    "Kruskal-Wallis"
  ),
  estadistico = round(c(rho_h1, u1_h2, h_stat), 4),
  p_valor = signif(c(p_h1, p_h2, p_h3), 4),
  tamano_efecto = c(
    sprintf("rho = %.4f", rho_h1),
    sprintf("r_biserial = %.4f", r_biserial_h2),
    sprintf("epsilon2 = %.4f", eps2_h3)
  ),
  decision = c(
    ifelse(p_h1 < alfa, "Se rechaza H0", "No se rechaza H0"),
    ifelse(p_h2 < alfa, "Se rechaza H0", "No se rechaza H0"),
    ifelse(p_h3 < alfa, "Se rechaza H0", "No se rechaza H0")
  ),
  stringsAsFactors = FALSE
)

cat("\n=== RESUMEN DE CONTRASTE DE HIPÓTESIS (N =", n_total, ") ===\n")
print(tabla_decision, row.names = FALSE)

cat("\n=== MEDIANAS POR GRUPO: H2 (EXCLAMACIÓN) ===\n")
print(as.data.frame(resumen_h2), row.names = FALSE)

cat("\n=== MEDIANAS POR GRUPO: H3 (MAYÚSCULAS) ===\n")
print(as.data.frame(resumen_h3), row.names = FALSE)

cat("\n=== POST-HOC POR PARES: H3 (WILCOXON + BH) ===\n")
print(as.data.frame(posthoc_h3), row.names = FALSE)

resultados_hipotesis <- list(
  tabla_decision = tabla_decision,
  h1_spearman = tidy(test_h1),
  h2_mann_whitney = tidy(test_h2) %>% mutate(r_biserial = r_biserial_h2),
  h2_resumen_grupos = resumen_h2,
  h3_kruskal = tidy(test_h3) %>% mutate(epsilon_squared = eps2_h3),
  h3_resumen_grupos = resumen_h3,
  h3_posthoc = posthoc_h3
)

saveRDS(resultados_hipotesis, file = ruta_salida_rds)

# ------------------------------------------------------------------------------
# 5. Gráficas de respaldo por hipótesis (300 dpi)
# ------------------------------------------------------------------------------
# Gráfica H1: Longitud del título vs Visualizaciones
p_h1_fig <- ggplot(datos, aes(x = longitud_total, y = views + 1)) +
  geom_point(alpha = 0.08, size = 0.8, color = "#2c3e50") +
  geom_smooth(method = "loess", se = TRUE, color = "#c0392b", linewidth = 0.9) +
  scale_y_log10(labels = scales::comma) +
  theme_minimal() +
  labs(
    title = "H1: Relación entre longitud del título y visualizaciones",
    subtitle = sprintf("Spearman rho = %.4f (p = %.2e)", rho_h1, p_h1),
    x = "Longitud del título (caracteres)",
    y = "Visualizaciones (escala log10)"
  )

ggsave(
  filename = file.path(dir_figuras, "09_h1_longitud_vs_views.png"),
  plot = p_h1_fig,
  width = 8,
  height = 5,
  dpi = 300
)

# Gráfica H2: Signos de exclamación vs Visualizaciones
p_h2_fig <- ggplot(datos, aes(x = grupo_exclamacion, y = views + 1, fill = grupo_exclamacion)) +
  geom_boxplot(alpha = 0.75, outlier.alpha = 0.1, show.legend = FALSE) +
  scale_y_log10(labels = scales::comma) +
  scale_fill_manual(values = c("#7f8c8d", "#2980b9")) +
  theme_minimal() +
  labs(
    title = "H2: Distribución de visualizaciones según uso de signos de exclamación",
    subtitle = sprintf("Mann-Whitney p = %.2e | r biserial = %.4f", p_h2, r_biserial_h2),
    x = NULL,
    y = "Visualizaciones (escala log10)"
  )

ggsave(
  filename = file.path(dir_figuras, "10_h2_exclamacion_vs_views.png"),
  plot = p_h2_fig,
  width = 7.5,
  height = 5,
  dpi = 300
)

# Gráfica H3: Uso de mayúsculas vs Visualizaciones
p_h3_fig <- ggplot(datos, aes(x = grupo_mayusculas, y = views + 1, fill = grupo_mayusculas)) +
  geom_boxplot(alpha = 0.75, outlier.alpha = 0.1, show.legend = FALSE) +
  scale_y_log10(labels = scales::comma) +
  scale_fill_manual(values = c("#95a5a6", "#3498db", "#1f618d")) +
  theme_minimal() +
  labs(
    title = "H3: Distribución de visualizaciones según porcentaje de mayúsculas",
    subtitle = sprintf("Kruskal-Wallis H = %.2f (p = %.2e) | epsilon² = %.4f", h_stat, p_h3, eps2_h3),
    x = "Nivel de uso de mayúsculas en el título",
    y = "Visualizaciones (escala log10)"
  )

ggsave(
  filename = file.path(dir_figuras, "11_h3_mayusculas_vs_views.png"),
  plot = p_h3_fig,
  width = 8,
  height = 5,
  dpi = 300
)

message("\n04_modelado.R ejecutado correctamente. Resultados guardados en ", ruta_salida_rds)