library(tidyverse)

# 1. Cargar datos intermedios
datos_unidos <- read_rds("data/processed/01_crudo_unido.rds")

# glimpse(datos_unidos) Solo verificar la estructura de los datos
glimpse(datos_unidos)
dim(datos_unidos) # Dimension del dataset 40451 filas  y 17 columnas

# Cuantos na s hay en cada columna
na_count <- colSums(is.na(datos_unidos))
print("Número de valores NA en cada columna:")
print(na_count)
# Hay 252 registros con categoría faltante, que es el 
# mismo número que se reportó en el script de lectura de datos.
# Cuando lo revisen no debería haber registros con categoría faltante o sí
# porque son archivos distintos

# Corregir categorías faltantes
# Identificar registros con categoría faltante
datos_unidos <- datos_unidos |>
    mutate(
        categoria = case_when(
            category_id == 29 ~ "Nonprofits & Activism",
            .default = categoria
    )
    )

# Pa' verificar que ya no hay registros con categoría faltante
na_count <- colSums(is.na(datos_unidos))
print("Número de valores NA en cada columna:")
print(na_count)
# 0 NA's en la columna de categoría, lo que indica que se corrigieron los registros faltantes.

# trendig_date es de tipo character, se debe convertir a tipo date
datos_unidos <- datos_unidos |>
    mutate(trending_date = as.Date(trending_date, format = "%y.%d.%m"))
#Comprobar que la conversión se realizó correctamente
glimpse(datos_unidos$trending_date)
sum(is.na(datos_unidos$trending_date)) # Verificar si hay valores NA después de la conversión

# Tambien publish_time es de tipo character, se debe convertir a tipo date
datos_unidos <- datos_unidos |>
    mutate(publish_time = as.Date(publish_time, format = "%Y-%m-%dT%H:%M:%S.%fZ"))
#Comprobar que la conversión se realizó correctamente
glimpse(datos_unidos$publish_time)
sum(is.na(datos_unidos$publish_time)) # Verificar si hay valores NA después de la conversión 

# 3. Verificar duplicados. Hay 2 columnas que pueden tener duplicados: video_id y title.
# De acuerdo a la clase de maestro Rojas, para mantener la integridad de los datos, se deben eliminar los duplicados en la columna video_id
# ya que es un identificador único para cada video.
# Guardar conteo esperado de videos únicos antes de reducir la tabla
videos_unicos_esperados <- n_distinct(datos_unidos$video_id)

# Agrupar por video_id, calcular días en tendencia y conservar el pico de vistas
datos_unidos <- datos_unidos |>
    group_by(video_id) |>
    mutate(dias_tendencia = n()) |>
    slice_max(order_by = views, n = 1, with_ties = FALSE) |>
    ungroup()

# Verificación: ambas cantidades deben ser idénticas
verif_1 = nrow(datos_unidos)
verf_2 = n_distinct(datos_unidos$video_id)
if (verif_1 == verf_2 & verif_1 == videos_unicos_esperados) {
    cat("Verificación exitosa: No hay duplicados en video_id y se conservaron los videos únicos esperados.\n")
} else {
    cat("Verificación fallida: Hay discrepancias en el conteo de videos únicos.\n")
}


# 4. Guardar dataset limpio para la siguiente etapa
# write_rds(datos_unidos, "data/processed/02_limpio.rds")
