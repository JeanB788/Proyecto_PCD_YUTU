library(tidyverse)
library(jsonlite)

# 1. Leer catálogo de categorías desde JSON
categorias_json <- fromJSON("data/raw/MX_category_id.json")

cat_df <- tibble(
  category_id = as.numeric(categorias_json$items$id),
  categoria = categorias_json$items$snippet$title
)

# 2. Leer dataset
datos_raw <- read_csv(
  "data/raw/MXvideos.csv",
  locale = locale(encoding = "Latin1"), # Para manejar acentos y caracteres especiales
  show_col_types = FALSE
)

# 3. Unir tablas
datos_unidos <- datos_raw |>
  left_join(cat_df, by = "category_id")

sin_categoria <- sum(is.na(datos_unidos$categoria))
cat("Registros importados:", nrow(datos_unidos), "\n")
cat("Registros sin categoría asociada:", sin_categoria, "\n")

# 4. Guardar objeto intermedio para el script de limpieza
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
write_rds(datos_unidos, "data/processed/01_crudo_unido.rds")

