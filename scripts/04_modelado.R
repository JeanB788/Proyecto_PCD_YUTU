library(tidyverse)
library(knitr)

# Prueba t de Student
t.test(log10(views) ~ tiene_exclamacion, data = datos_prueba)

# Correlación de Spearman y mapa de calor
vars_num <- datos_prueba |> select(views, longitud_caracteres, longitud_palabras, prop_mayusculas, tasa_interaccion)

matriz_cor <- cor(vars_num, method = "spearman", use = "complete.obs")
kable(round(matriz_cor, 2), caption = "Matriz de correlación de Spearman")

mapa_calor <- matriz_cor |>
  as.data.frame() |>
  rownames_to_column("var1") |>
  pivot_longer(-var1, names_to = "var2", values_to = "correlacion") |>
  ggplot(aes(x = var1, y = var2, fill = correlacion)) +
  geom_tile(color = "#FFFFFF") +
  geom_text(aes(label = round(correlacion, 2)), size = 3) +
  scale_fill_gradient2(limits = c(-1, 1)) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 30, hjust = 1)) +
  labs(x = NULL, y = NULL, fill = "Rho", title = "Mapa de calor: correlación de Spearman")

print(mapa_calor)

# Regresión logística y matriz de confusión
datos_prueba <- datos_prueba |>
  mutate(es_viral = if_else(views >= median(views, na.rm = TRUE), 1, 0))

set.seed(123)
indices <- sample(seq_len(nrow(datos_prueba)), size = 0.8 * nrow(datos_prueba))
train <- datos_prueba[indices, ]
test  <- datos_prueba[-indices, ]

modelo <- glm(
  es_viral ~ longitud_caracteres + longitud_palabras + prop_mayusculas + tiene_exclamacion,
  data = train,
  family = binomial
)

probabilidades <- predict(modelo, newdata = test, type = "response")
prediccion <- ifelse(probabilidades >= 0.5, "Viral (1)", "No viral (0)")
real <- ifelse(test$es_viral == 1, "Viral (1)", "No viral (0)")

matriz_confusion <- table(Real = real, Predicho = prediccion)
print(matriz_confusion)
kable(matriz_confusion, caption = "Matriz de confusión del modelo logístico")
