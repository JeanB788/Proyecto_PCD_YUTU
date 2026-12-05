
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(broom)
  library(car)
  library(sandwich)
  library(lmtest)
  library(MASS)
})

# ------------------------------------------------------------------------------
# 1. Rutas y validación inicial de insumos (Etapa 02)
# ------------------------------------------------------------------------------
ruta_limpio     <- "data/processed/02_limpio.rds"
ruta_titulos    <- "data/processed/02_caracteristicas_titulos.rds"
ruta_salida_rds <- "data/processed/04_resultados_modelos.rds"
dir_figuras     <- "reporte/figuras"

stopifnot(
  file.exists(ruta_limpio),
  file.exists(ruta_titulos)
)

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
dir.create(dir_figuras, recursive = TRUE, showWarnings = FALSE)

df_limpio  <- readRDS(ruta_limpio)
df_titulos <- readRDS(ruta_titulos)

n_inicial <- nrow(df_limpio)
stopifnot(
  n_inicial > 0,
  nrow(df_titulos) == n_inicial,
  "video_id" %in% names(df_limpio),
  "video_id" %in% names(df_titulos),
  !anyDuplicated(df_limpio$video_id),
  !anyDuplicated(df_titulos$video_id),
  setequal(df_limpio$video_id, df_titulos$video_id)
)

# Evitar columnas duplicadas (title.x / title.y) al hacer left_join 1:1
if ("title" %in% names(df_titulos) && "title" %in% names(df_limpio)) {
  df_titulos <- df_titulos %>% dplyr::select(-title)
}

datos <- df_limpio %>%
  left_join(df_titulos, by = "video_id")

stopifnot(nrow(datos) == n_inicial, !anyDuplicated(datos$video_id))

# ------------------------------------------------------------------------------
# 2. Preparación de variables y control de colinealidad
# ------------------------------------------------------------------------------
stopifnot(all(c("likes", "comment_count") %in% names(datos)))
interacciones <- dplyr::coalesce(datos$likes, 0) +
  dplyr::coalesce(datos$comment_count, 0)
datos$tasa_interaccion <- ifelse(datos$views > 0, interacciones / datos$views, 0)

if (!"longitud_total" %in% names(datos)) {
  if ("title" %in% names(datos)) {
    datos$longitud_total <- nchar(as.character(datos$title))
  } else if ("caracteres_sin_espacios" %in% names(datos)) {
    datos$longitud_total <- as.numeric(datos$caracteres_sin_espacios)
  } else {
    stop("No se encontró una variable para calcular longitud_total.")
  }
}

rasgos_binarios <- c(
  "usa_exclamacion",
  "usa_interrogacion",
  "incluye_numeros",
  "usa_separadores",
  "usa_emojis",
  "usa_hashtags"
)

rasgos_cuantitativos <- c(
  "num_palabras",
  "longitud_total",
  "pct_mayusculas",
  "pct_letras"
)

vars_requeridas <- c(
  "categoria", "views", "tasa_interaccion", "dias_tendencia",
  rasgos_binarios, rasgos_cuantitativos
)

stopifnot(all(vars_requeridas %in% names(datos)))

datos <- datos %>%
  mutate(
    categoria = as.factor(categoria),
    categoria = stats::relevel(categoria, ref = names(which.max(table(categoria)))),
    across(all_of(rasgos_binarios), ~ as.integer(as.logical(.x))),
    views = as.numeric(views),
    tasa_interaccion = as.numeric(tasa_interaccion),
    dias_tendencia = as.numeric(dias_tendencia),
    across(all_of(rasgos_cuantitativos), as.numeric),
    log10_views = log10(pmax(views, 0) + 1),
    log10_interaccion = log10(pmax(tasa_interaccion, 0) + 1e-6),
    dias_adicionales = pmax(as.integer(dias_tendencia) - 1L, 0L),
    num_palabras_c = num_palabras - mean(num_palabras, na.rm = TRUE),
    num_palabras_c_sq = num_palabras_c^2
  )

n_vars_requeridas <- c("video_id", vars_requeridas)
stopifnot(!anyNA(datos[, n_vars_requeridas]))

datos <- datos %>%
  mutate(
    num_palabras_s = as.numeric(scale(num_palabras_c)),
    num_palabras_c_sq_s = as.numeric(scale(num_palabras_c_sq)),
    pct_mayusculas_s = as.numeric(scale(pct_mayusculas))
  )

predictores_modelo <- c(
  rasgos_binarios,
  "num_palabras_s",
  "num_palabras_c_sq_s",
  "pct_mayusculas_s",
  "categoria"
)

predictores_persistencia <- c(
  rasgos_binarios,
  "num_palabras_s",
  "pct_mayusculas_s",
  "categoria"
)

modelo_vif_check <- lm(
  as.formula(paste(
    "log10_views ~",
    paste(predictores_modelo, collapse = " + ")
  )),
  data = datos
)
vif_vals <- car::vif(modelo_vif_check)
vif_max <- if (is.matrix(vif_vals)) {
  max(vif_vals[, "GVIF^(1/(2*Df))"], na.rm = TRUE)
} else {
  max(vif_vals, na.rm = TRUE)
}
stopifnot(is.finite(vif_max), vif_max < 5)

# ------------------------------------------------------------------------------
# 3. Pruebas de hipótesis bivariadas (no paramétricas + BH)
# ------------------------------------------------------------------------------
metricas_resp <- c("views", "tasa_interaccion", "dias_tendencia")

lista_mwu <- list()
for (r_bin in rasgos_binarios) {
  for (met in metricas_resp) {
    tmp <- datos %>% dplyr::select(all_of(c(r_bin, met)))
    grupos <- tmp[[r_bin]]
    respuesta <- tmp[[met]]
    n0 <- sum(grupos == 0L)
    n1 <- sum(grupos == 1L)

    if (n0 == 0 || n1 == 0) {
      estadistico_W <- NA_real_
      p_valor <- NA_real_
      r_biserial <- NA_real_
    } else {
      wt <- suppressWarnings(wilcox.test(
        respuesta[grupos == 1L],
        respuesta[grupos == 0L],
        exact = FALSE
      ))
      U1 <- as.numeric(wt$statistic) - n1 * (n1 + 1) / 2
      r_biserial <- 2 * U1 / (n1 * n0) - 1
      estadistico_W <- as.numeric(wt$statistic)
      p_valor <- wt$p.value
    }

    lista_mwu[[length(lista_mwu) + 1]] <- data.frame(
      variable_binaria = r_bin,
      metrica = met,
      n_grupo_0 = n0,
      n_grupo_1 = n1,
      estadistico_W = estadistico_W,
      p_valor = p_valor,
      correlacion_biserial_rangos = r_biserial,
      stringsAsFactors = FALSE
    )
  }
}
pruebas_mann_whitney <- bind_rows(lista_mwu) %>%
  mutate(p_ajustado_BH = p.adjust(p_valor, method = "BH"))

lista_spearman <- list()
for (r_cuant in rasgos_cuantitativos) {
  for (met in metricas_resp) {
    x <- datos[[r_cuant]]
    y <- datos[[met]]
    if (dplyr::n_distinct(x) < 2 || dplyr::n_distinct(y) < 2) {
      rho <- NA_real_
      p_valor <- NA_real_
    } else {
      ct <- suppressWarnings(cor.test(x, y, method = "spearman", exact = FALSE))
      rho <- as.numeric(ct$estimate)
      p_valor <- ct$p.value
    }

    lista_spearman[[length(lista_spearman) + 1]] <- data.frame(
      variable_cuantitativa = r_cuant,
      metrica = met,
      n = length(x),
      rho_spearman = rho,
      p_valor = p_valor,
      stringsAsFactors = FALSE
    )
  }
}
correlaciones_spearman <- bind_rows(lista_spearman) %>%
  mutate(p_ajustado_BH = p.adjust(p_valor, method = "BH"))

lista_kruskal <- list()
for (met in metricas_resp) {
  if (dplyr::n_distinct(datos$categoria) < 2 ||
      dplyr::n_distinct(datos[[met]]) < 2) {
    tidy_kt <- data.frame(
      statistic = NA_real_,
      p.value = NA_real_,
      parameter = NA_real_,
      method = "Kruskal-Wallis",
      metrica = met,
      n = nrow(datos),
      epsilon_squared = NA_real_
    )
  } else {
    kt <- kruskal.test(datos[[met]] ~ datos$categoria)
    tidy_kt <- broom::tidy(kt)
    tidy_kt$metrica <- met
    tidy_kt$n <- nrow(datos)
    n_categorias <- dplyr::n_distinct(datos$categoria)
    tidy_kt$epsilon_squared <- max(
      0,
      (as.numeric(kt$statistic) - n_categorias + 1) /
        (nrow(datos) - n_categorias)
    )
  }

  lista_kruskal[[length(lista_kruskal) + 1]] <- tidy_kt
}
prueba_kruskal <- bind_rows(lista_kruskal) %>%
  mutate(p_ajustado_BH = p.adjust(p.value, method = "BH"))

# ------------------------------------------------------------------------------
# 4. Modelos multivariados con control de categoría
# ------------------------------------------------------------------------------
formula_alcance <- as.formula(paste(
  "log10_views ~",
  paste(predictores_modelo, collapse = " + ")
))

formula_interaccion <- as.formula(paste(
  "log10_interaccion ~",
  paste(predictores_modelo, collapse = " + ")
))

mod_alcance <- lm(formula_alcance, data = datos)
mod_interaccion <- lm(formula_interaccion, data = datos)

formula_persistencia_nb <- as.formula(paste(
  "dias_adicionales ~",
  paste(predictores_persistencia, collapse = " + ")
))

mod_persistencia <- MASS::glm.nb(
  formula_persistencia_nb,
  data = datos,
  control = glm.control(maxit = 200, epsilon = 1e-8)
)

vcov_hc3_alcance <- sandwich::vcovHC(mod_alcance, type = "HC3")
vcov_hc3_interaccion <- sandwich::vcovHC(mod_interaccion, type = "HC3")

tidy_alcance <- lmtest::coeftest(mod_alcance, vcov. = vcov_hc3_alcance) %>%
  broom::tidy() %>%
  mutate(
    modelo = "alcance_log10_views_HC3",
    conf.low = estimate - 1.96 * std.error,
    conf.high = estimate + 1.96 * std.error,
    p.adjust_BH = p.adjust(p.value, method = "BH")
  )

tidy_interaccion <- lmtest::coeftest(mod_interaccion, vcov. = vcov_hc3_interaccion) %>%
  broom::tidy() %>%
  mutate(
    modelo = "interaccion_log10_HC3",
    conf.low = estimate - 1.96 * std.error,
    conf.high = estimate + 1.96 * std.error,
    p.adjust_BH = p.adjust(p.value, method = "BH")
  )

tidy_persistencia <- broom::tidy(mod_persistencia, conf.int = FALSE, exponentiate = FALSE) %>%
  mutate(
    modelo = "persistencia_binomial_negativa",
    conf.low = estimate - qnorm(0.975) * std.error,
    conf.high = estimate + qnorm(0.975) * std.error,
    irr = exp(estimate),
    irr_conf.low = exp(conf.low),
    irr_conf.high = exp(conf.high),
    p.adjust_BH = p.adjust(p.value, method = "BH")
  )

normalizar_glance <- function(df_g, nombre_mod) {
  if ("logLik" %in% names(df_g)) {
    df_g$logLik <- as.numeric(df_g$logLik)
  }
  if ("AIC" %in% names(df_g)) {
    df_g$AIC <- as.numeric(df_g$AIC)
  }
  if ("BIC" %in% names(df_g)) {
    df_g$BIC <- as.numeric(df_g$BIC)
  }
  df_g$modelo <- nombre_mod
  df_g
}

glance_alcance <- normalizar_glance(broom::glance(mod_alcance), "alcance_log10_views_HC3")
glance_interaccion <- normalizar_glance(broom::glance(mod_interaccion), "interaccion_log10_HC3")
glance_persistencia <- normalizar_glance(broom::glance(mod_persistencia), "persistencia_binomial_negativa")

resumen_modelos <- list(
  coeficientes = bind_rows(tidy_alcance, tidy_interaccion, tidy_persistencia),
  ajuste_modelos = bind_rows(glance_alcance, glance_interaccion, glance_persistencia),
  vif_alcance = car::vif(mod_alcance),
  vif_max_ajustado = vif_max
)

# ------------------------------------------------------------------------------
# 5. Exportación de resultados y figuras (300 dpi)
# ------------------------------------------------------------------------------
resultados_finales <- list(
  pruebas_mann_whitney = pruebas_mann_whitney,
  correlaciones_spearman = correlaciones_spearman,
  prueba_kruskal = prueba_kruskal,
  resumen_modelos = resumen_modelos
)

saveRDS(resultados_finales, file = ruta_salida_rds)

datos_plot <- datos %>%
  mutate(
    z_log10_views = as.numeric(scale(log10_views)),
    z_log10_interaccion = as.numeric(scale(log10_interaccion)),
    across(
      all_of(c(rasgos_binarios, "num_palabras_s", "num_palabras_c_sq_s", "pct_mayusculas_s")),
      ~ as.numeric(scale(.x)),
      .names = "z_{.col}"
    )
  )

predictores_plot <- c(
  paste0("z_", rasgos_binarios),
  "z_num_palabras_s",
  "z_num_palabras_c_sq_s",
  "z_pct_mayusculas_s",
  "categoria"
)

formula_plot_alcance <- as.formula(paste(
  "z_log10_views ~",
  paste(predictores_plot, collapse = " + ")
))

formula_plot_interaccion <- as.formula(paste(
  "z_log10_interaccion ~",
  paste(predictores_plot, collapse = " + ")
))

mod_plot_alcance <- lm(formula_plot_alcance, data = datos_plot)
mod_plot_interaccion <- lm(formula_plot_interaccion, data = datos_plot)

tidy_plot <- function(modelo, nombre) {
  vc <- sandwich::vcovHC(modelo, type = "HC3")

  lmtest::coeftest(modelo, vcov. = vc) %>%
    broom::tidy() %>%
    mutate(
      modelo = nombre,
      conf.low = estimate - qnorm(0.975) * std.error,
      conf.high = estimate + qnorm(0.975) * std.error
    )
}

etiquetas_rasgos <- c(
  z_usa_exclamacion = "Usa exclamación (por DE)",
  z_usa_interrogacion = "Usa interrogación (por DE)",
  z_incluye_numeros = "Incluye números (por DE)",
  z_usa_separadores = "Usa separadores (por DE)",
  z_usa_emojis = "Usa emojis (por DE)",
  z_usa_hashtags = "Usa hashtags (por DE)",
  z_num_palabras_s = "Número de palabras (por DE)",
  z_num_palabras_c_sq_s = "Número de palabras (cuadrático)",
  z_pct_mayusculas_s = "Porcentaje de mayúsculas (por DE)"
)

datos_forest <- bind_rows(
  tidy_plot(mod_plot_alcance, "Alcance"),
  tidy_plot(mod_plot_interaccion, "Interacción")
) %>%
  filter(term %in% names(etiquetas_rasgos)) %>%
  mutate(term = unname(etiquetas_rasgos[term]))

p_forest <- ggplot(
  datos_forest,
  aes(x = estimate, y = reorder(term, estimate), color = modelo)
) +
  geom_vline(
    xintercept = 0,
    linetype = "dashed",
    color = "gray40"
  ) +
  geom_errorbar(
    aes(xmin = conf.low, xmax = conf.high),
    width = 0.2,
    orientation = "y",
    position = position_dodge(width = 0.5)
  ) +
  geom_point(position = position_dodge(width = 0.5), size = 2) +
  theme_minimal() +
  labs(
    title = "Coeficientes estandarizados de rasgos del título (IC 95%)",
    subtitle = "Efecto por desviación estándar; categoría incluida como control",
    x = "Coeficiente estandarizado",
    y = NULL,
    color = "Modelo"
  )

ggsave(
  filename = file.path(dir_figuras, "09_coeficientes_modelos.png"),
  plot = p_forest,
  width = 8,
  height = 5,
  dpi = 300
)

df_diag <- bind_rows(
  data.frame(
    ajustados = fitted(mod_alcance),
    residuos = residuals(mod_alcance, type = "pearson"),
    modelo = "Alcance"
  ),
  data.frame(
    ajustados = fitted(mod_interaccion),
    residuos = residuals(mod_interaccion, type = "pearson"),
    modelo = "Interacción"
  ),
  data.frame(
    ajustados = fitted(mod_persistencia),
    residuos = residuals(mod_persistencia, type = "pearson"),
    modelo = "Persistencia"
  )
)

p_diag <- ggplot(df_diag, aes(x = ajustados, y = residuos)) +
  geom_point(alpha = 0.25, size = 1) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "red") +
  facet_wrap(~ modelo, scales = "free") +
  theme_minimal() +
  labs(
    title = "Diagnóstico de residuos de los modelos",
    x = "Valores ajustados",
    y = "Residuos de Pearson"
  )

ggsave(
  filename = file.path(dir_figuras, "10_diagnostico_modelos.png"),
  plot = p_diag,
  width = 8,
  height = 5,
  dpi = 300
)

message("04_modelado.R ejecutado correctamente. Resultados guardados en ", ruta_salida_rds)