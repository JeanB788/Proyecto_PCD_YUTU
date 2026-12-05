library(tidyverse)

set.seed(2026) # para reproducibilidad de resultados

ruta_limpio  <- "data/processed/02_limpio.rds"
ruta_titulos <- "data/processed/02_caracteristicas_titulos.rds"

stopifnot(file.exists(ruta_limpio), file.exists(ruta_titulos))

limpio  <- read_rds(ruta_limpio)
titulos <- read_rds(ruta_titulos) |> dplyr::select(-title) # Sin titulo para evitar duplicidad de columnas al unir tablas

# 1. Preparar datos para modelado

# Union de tablas
datos_modelado <- limpio|>
    left_join(titulos, by = c("video_id"))

#para si hay duplicados en video_id
stopifnot(!anyDuplicated(datos_modelado$video_id))

vars_modelo <- c(
    "views", "tasa_interaccion", "dias_tendencia", "categoria",
    "usa_exclamacion", "usa_interrogacion", "incluye_numeros",
    "usa_separadores", "usa_emojis", "usa_hashtags",
    "num_palabras", "longitud_total", "pct_mayusculas", "pct_letras"
)

stopifnot(
    nrow(datos_modelado) == nrow(limpio),
    n_distinct(datos_modelado$video_id) == nrow(datos_modelado),
    all(vars_modelo %in% names(datos_modelado)),
    all(colSums(is.na(datos_modelado[, vars_modelo])) == 0)
)

print("Paso pruebas completado: no hay duplicados, todas las variables necesarias están presentes y no hay NA en las variables de modelado.")


