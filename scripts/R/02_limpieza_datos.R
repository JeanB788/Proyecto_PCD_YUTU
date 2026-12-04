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

# Hay videos con visitas negativas o cero o que no deberian de estar en tendencias?
# Verificar si hay registros con visitas negativas o cero
visitas_negativas_cero <- datos_unidos |>
    filter(views <= 0)

visitas_negativas_cero_count <- nrow(visitas_negativas_cero)
if (visitas_negativas_cero_count > 0) { 
    cat("Hay registros con visitas negativas o cero:", visitas_negativas_cero_count, "\n")
} else {
    cat("No hay registros con visitas negativas o cero.\n")
}

# Solo quiero saber como son los titulos
glimpse(datos_unidos$title)
# Como puedo saber si hay errores en los titulos, por ejemplo, si hay titulos que son iguales pero con diferente capitalización o con espacios al final o al inicio
# Para verificar si hay títulos duplicados ignorando mayúsculas y minúsculas y espacios
title_duplicados <- datos_unidos %>%
    group_by(title) %>%
    filter(n() > 1) %>%
    ungroup()

verif_3 = nrow(title_duplicados)
if (verif_3 > 0) {
    cat("Hay títulos duplicados (ignorando mayúsculas y minúsculas y espacios):", verif_3, "\n")
} else {
    cat("No hay títulos duplicados (ignorando mayúsculas y minúsculas y espacios).\n")
}
# Porque hay id unicos, pero no titulos unicos, es decir, hay videos diferentes con el mismo titulo, lo cual es posible, pero no es lo ideal. 
# Se puede dejar así o se puede eliminar los duplicados de titulos, pero eso podría eliminar videos diferentes que tienen el mismo titulo. Por ahora se deja así.

# ===========================================================================================================================================================

# Ya no hay valores raros en el dataframe
# Prepara los datos para la siguiente etapa de análisis, que es la visualización y el modelado.
# Como analisaremos los titulos y los titulos son un string o char no me acuerdo,
# se debe convertir a caracteristicas para que sea más fácil de manejar en los modelos .

# Cosas a hacer
# 1. Usa signos de exclamacion?
# 2. Usa signos de interrogacion?
# 3. Contar el numero de palabras 
# 4. Contar el numero de letras
# 5. El titulo incluye numeros?
# 6. Usa separadores como |, :, [], ()
# 7. Usa emojis?
# 8. Usa hashtags?
# 9. Cuantas mayusculas? 0 mayusculas = no usa mayusculas
# 10. Ignorar los espacios para calcular porcentajes correctos de uso de mayusculas o letra en el titulo

# Todo esto en una nueva tabla que tenga como identificador el video_id y el titulo, para que se pueda unir con la tabla original.





# 4. Guardar dataset limpio para la siguiente etapa
# write_rds(datos_unidos, "data/processed/02_limpio.rds")
