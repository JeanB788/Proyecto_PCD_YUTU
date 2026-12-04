# Seleccionar solo variables numéricas relevantes
vars_num <- datos_prueba %>%
  select(
    views, likes, dislikes, comment_count,
    longitud_caracteres, longitud_palabras, prop_mayusculas, tasa_interaccion
  )

# Matriz de correlación (Spearman es ideal porque views/likes tienen valores extremos)
matriz_cor <- cor(vars_num, use = "complete.obs", method = "spearman")

kable(round(matriz_cor, 2), caption = "Matriz de correlación (Spearman)")

matriz_cor %>%
  as.data.frame() %>%
  rownames_to_column("var1") %>%
  pivot_longer(-var1, names_to = "var2", values_to = "correlacion") %>%
  ggplot(aes(x = var1, y = var2, fill = correlacion)) +
  geom_tile(color = "white") +
  geom_text(aes(label = round(correlacion, 2)), size = 3) +
  scale_fill_gradient2(low = "#d73027", mid = "white", high = "#1a9850", midpoint = 0, limits = c(-1, 1)) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
  labs(title = "Mapa de calor de correlaciones", x = NULL, y = NULL, fill = "r")