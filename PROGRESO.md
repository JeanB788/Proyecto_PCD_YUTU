# 📊 Seguimiento del Proyecto Final: P7. Títulos y Popularidad de Videos (YouTube México)

**Unidad de Aprendizaje:** Programación para Ciencia de Datos (Prof. Ricardo Ramos Aguilar)  
**Institución:** UPIIT-IPN · Licenciatura en Ciencia de Datos (III Semestre)  
**Fuente de datos:** *Trending YouTube Video Statistics* (Kaggle — Archivo de México `MXvideos.csv`)  
**Fecha límite de entrega y presentación:** Viernes, 4 de diciembre de 2026  

> 💡 **Cómo usar este archivo en GitHub:** Este documento utiliza *Task Lists* nativas de GitHub (`- [ ]`). Puedes hacer clic directamente en las casillas desde la interfaz web de tu repositorio para marcar el avance; GitHub actualizará automáticamente la barra de progreso en la vista del repositorio y registrará el cambio.

---

## 👥 Asignación de Roles del Equipo (4 Integrantes)

*Actualicen los nombres en cuanto definan los roles hoy mismo. Recuerden que para el **Criterio 2.8 (Dominio individual, 15 pts)** y la política de IA, todos deben saber explicar cualquier línea de código, método estadístico o cifra del artículo.*

| Rol | Integrante | Responsabilidades Clave |
| :--- | :--- | :--- |
| **[Integrante 1]** | `@usuario-github-1` *(Nombre)* | **Arquitectura y Reproducibilidad:** Repo GitHub, Quarto, `renv`/paquetes, rutas relativas, `README.md`, ejecución en sesión limpia y demo en vivo. |
| **[Integrante 2]** | `@usuario-github-2` *(Nombre)* | **Datos, Limpieza y EDA:** Descarga/carga por código de Kaggle (`MXvideos.csv`), diccionario/licencia, faltantes, duplicados, `stopifnot()`, regex (`stringr`) y gráficas EDA. |
| **[Integrante 3]** | `@usuario-github-3` *(Nombre)* | **Métodos y Experimentación:** Mapa pregunta-método, supuestos, Spearman con IC, Wilcoxon, regresión lineal, comparación por categoría, videos repetidos, línea base y corrección de Holm. |
| **[Integrante 4]** | `@usuario-github-4` *(Nombre)* | **Investigación y Artículo LNCS:** Revisión de $\ge 6$ fuentes académicas, redacción/compilación en LaTeX (`llncs`, $\le 10$ págs., $\ge 8$ refs.), diapositivas y auditoría de la Bitácora de IA. |

---

## 🗓️ Plan Operativo Ajustado (26 de Noviembre – 4 de Diciembre de 2026)

### Día 1 (Hoy) — Jueves 26 de noviembre: Arranque Técnico, Roles y Datos de Kaggle
*Etapas 1, 2 (inicio) y 3 · Criterios impactados: `1.1`, `1.2`, `1.10`, `2.1`, `2.3`, `3.3`*

- [ ] **Equipo:** Sortear los 4 roles, actualizar la tabla superior y crear `bitacora_ia.csv` (o `.md`) para registrar consultas hechas en VS Code / Antigravity.
- [ ] **[Integrante 1]:** Crear repositorio en GitHub con carpetas (`data/raw`, `data/processed`, `scripts`, `reporte`, `articulo_lncs`, `presentacion`), archivo `.Rproj` y `.gitignore` (excluyendo archivos $>50\text{ MB}$ si aplica).
- [ ] **[Integrante 1]:** Verificar instalación de R, RStudio/Posit y Quarto CLI; renderizar un archivo de prueba `reporte/prueba.qmd` y subirlo al repo.
- [ ] **[Integrante 2]:** Programar `scripts/01_obtencion.R` para importar `MXvideos.csv` y `MX_category_id.json` (Kaggle) por código (`readr`, `jsonlite`) usando rutas relativas (o descarga vía API de Kaggle/script reproducible).
- [ ] **[Integrante 2]:** Crear `data/README_datos.md` documentando: institución/autor en Kaggle, URL exacta, fecha de consulta, licencia, unidad de observación, tamaño $n$, variables y periodo cubierto.
- [ ] **[Integrante 3]:** Redactar `docs/variables.md` con la operacionalización exacta de: longitud del título (caracteres y palabras), uso de mayúsculas (conteo y proporción), signos de exclamación (`!`, `¡`), vistas y tasa de interacción, p. ej., $(\text{likes} + \text{comment\_count}) / \text{views}$.
- [ ] **[Integrante 4]:** Redactar delimitación formal del problema (qué, quién, dónde, cuándo) y verificar que la plantilla LaTeX Springer LNCS (`llncs`) compile en blanco (local o Overleaf).

---

### Día 2 — Viernes 27 de noviembre: Antecedentes y Limpieza Rigurosa (Control #2)
*Etapas 2, 3 y 4 · Criterios impactados: `1.3`, `1.6`, `1.10`, `2.1`, `2.2`, `3.3`, `3.4`, `3.5`, `3.10`*

- [ ] **[Integrante 4]:** Revisar 6 a 8 fuentes académicas (Google Académico, SciELO, Redalyc) sobre rasgos de títulos, *clickbait*, métricas de YouTube y sesgo en tendencias; crear matriz comparativa e iniciar `referencias.bib` en estilo Springer.
- [ ] **[Integrante 3]:** Redactar pregunta de investigación, objetivo general, 3 objetivos específicos (con verbos de investigación: *estimar*, *comparar*, *evaluar*) e hipótesis comprobables, más el mapa `pregunta -> variable -> método -> supuestos`.
- [ ] **[Integrante 2]:** Programar `scripts/02_limpieza.R`: tabla de faltantes por variable con decisión justificada; detección de duplicados exactos e inconsistencias (`views == 0`, categorías faltantes, fechas mal formateadas, codificación UTF-8 de español).
- [ ] **[Integrante 2]:** Identificar y etiquetar videos repetidos en días sucesivos (por `video_id`) **sin borrarlos aún**, para usarlos en el análisis de sensibilidad del Día 5; registrar $n$ antes y después de cada filtro e incluir aserciones `stopifnot()`.
- [ ] **[Integrante 3]:** Crear funciones propias en `scripts/R/funciones_texto.R` con `stringr` y expresiones regulares para extraer longitud, mayúsculas y signos de exclamación (probadas manualmente en una muestra con acentos, `¡` y emojis) y guardar `data/processed/videos_limpio.rds`.
- [ ] **[Integrante 1]:** Inicializar `renv::init()` (o estandarizar `sessionInfo()`), crear estructura maestra `reporte/proyecto_p7.qmd` y validar en sesión limpia que `01_obtencion.R` y `02_limpieza.R` corren sin errores.
- [ ] **Equipo:** Actualizar `bitacora_ia.csv` con las consultas y verificaciones del día.

---

### Día 3 — Sábado 28 de noviembre: Análisis Exploratorio (EDA) y Borrador LNCS
*Etapa 5 + Artículo · Criterios impactados: `1.4`, `1.6`, `2.3`, `3.5`, `3.6`*

- [ ] **[Integrante 2]:** Programar `scripts/03_eda.R`: calcular media, mediana, DE, RIQ, CV y asimetría para todas las variables numéricas; generar tablas de frecuencia (categorías de YouTube, presencia de `!`) y tablas cruzadas.
- [ ] **[Integrante 2]:** Evaluar valores atípicos con la regla $1.5 \times \text{RIQ}$ e investigarlos (documentando por qué se conservan valores virales válidos).
- [ ] **[Integrante 3]:** Evaluar distribuciones originales vs. transformación logarítmica ($\log_{10}$ o $\log(x+1)$ en vistas y tasa de interacción) y calcular matrices de correlación de Pearson y Spearman, justificando Spearman ante asimetría y colas pesadas.
- [ ] **[Integrante 1]:** Generar gráficas legibles con `ggplot2` (distribuciones antes/después de `log`, boxplots por categoría y por signos de exclamación, dispersión suavizada), integrarlas en `proyecto_p7.qmd` con interpretación escrita y exportar figuras para LaTeX.
- [ ] **[Integrante 4]:** Redactar en LaTeX (`llncs`) las secciones *Introducción y planteamiento*, *Trabajos relacionados* (sintetizando y comparando fuentes) y el avance de *Datos y metodología*.
- [ ] **Equipo:** Actualizar `bitacora_ia.csv`.

---

### Día 4 — Domingo 29 de noviembre: Métodos Estadísticos y Verificación de Supuestos
*Etapa 6 · Criterios impactados: `1.5`, `1.6`, `1.8`, `1.9`, `2.4`, `3.6`*

- [ ] **[Integrante 3]:** Programar `scripts/04_metodos.R` fijando semilla (`set.seed()`) y documentando explícitamente para cada método: **(i) pregunta que responde**, **(ii) supuestos** y **(iii) verificación de supuestos**.
- [ ] **[Integrante 3]:** Ejecutar correlación de Spearman con IC bootstrap (`infer`/`rsample`), prueba de Wilcoxon (con vs. sin signos de exclamación; alto vs. bajo uso de mayúsculas) con tamaño del efecto (`rstatix`/`effectsize`) y regresión lineal sobre respuestas transformadas con logaritmo (`broom`).
- [ ] **[Integrante 2]:** Generar diagnósticos de supuestos de regresión (linealidad, normalidad de residuos, homocedasticidad, VIF, distancia de Cook con `performance`) y verificar supuestos de Wilcoxon y Spearman.
- [ ] **[Integrante 1]:** Integrar resultados dinámicos de `04_metodos.R` en `reporte/proyecto_p7.qmd` (sin teclear cifras a mano) y probar ejecución en sesión limpia.
- [ ] **[Integrante 4]:** Redactar en LaTeX la sección *Métodos estadísticos y experimentales* con fórmulas, justificación y referencias metodológicas (bootstrap, tidymodels, declaración ASA sobre valores $p$).
- [ ] **Equipo:** Actualizar `bitacora_ia.csv`.

---

### Día 5 — Lunes 30 de noviembre: Experimentación, Sensibilidad y Línea Base
*Etapa 7 · Criterios impactados: `1.6`, `1.7`, `1.8`, `1.9`, `3.6`, `3.7`*

- [ ] **[Integrante 3]:** Programar `scripts/05_experimentos.R` con **Experimento 1 (Comparación por categoría de video):** estratificar análisis por categorías principales de México y aplicar **corrección de Holm** por comparaciones múltiples.
- [ ] **[Integrante 3]:** Ejecutar **Experimento 2 (Tratamiento de videos repetidos en días sucesivos):** comparar resultados usando todos los registros vs. dataset deduplicado (p. ej., primera aparición o máximo desempeño por `video_id`).
- [ ] **[Integrante 2]:** Evaluar desempeño predictivo/explicativo mediante partición entrenamiento/prueba o validación cruzada (`rsample`, `yardstick`) con preprocesamiento dentro del remuestreo (cero fuga de información) y comparar contra **línea base** (modelo nulo / media) usando $\text{RMSE}$, $\text{MAE}$ y $R^2$.
- [ ] **[Integrante 1]:** Crear figuras finales de resultados (coeficientes con IC, $\rho$ por categoría, sensibilidad por deduplicación) y exportar tabla maestra `output/cifras_articulo.csv` desde R.
- [ ] **[Integrante 4]:** Construir tablas LaTeX (`booktabs`) de resultados usando exclusivamente `output/cifras_articulo.csv` y estructurar el guion de la presentación (12 minutos).
- [ ] **Equipo:** Actualizar `bitacora_ia.csv`.

---

### Día 6 — Martes 1 de diciembre: Interpretación, Limitaciones y Discusión (Control #3)
*Etapa 8 · Criterios impactados: `1.9`, `2.6`, `2.7`, `3.7`, `3.8`, `3.9`*

- [ ] **[Integrante 3]:** Redactar interpretación de hallazgos en `proyecto_p7.qmd` reportando magnitud, IC y relevancia práctica, usando estrictamente lenguaje de asociación (nunca causalidad ni mal uso de $p < 0.05$).
- [ ] **[Integrante 2]:** Redactar análisis de limitaciones y amenazas a la validez en tres ejes: **(a) validez interna** (variables confusoras: miniatura, suscriptores, algoritmo), **(b) validez externa** (generalización a México y periodo del dataset) y **(c) validez de datos** (**sesgo de selección** al analizar solo videos que llegaron a tendencias y registros repetidos).
- [ ] **[Integrante 4]:** Redactar en LaTeX las secciones *Resultados y discusión* (contrastando con los 6–8 trabajos relacionados), *Limitaciones y amenazas a la validez* y *Conclusiones y trabajo futuro*.
- [ ] **[Integrante 1]:** Ejecutar auditoría interna #3 verificando coherencia total entre `proyecto_p7.qmd` y el borrador LaTeX (y solicitar asesoría breve al profesor si hay disponibilidad).
- [ ] **Equipo:** Actualizar `bitacora_ia.csv`.

---

### Día 7 — Miércoles 2 de diciembre: Cierre de Quarto, Artículo LNCS y Diapositivas
*Etapa 9 (Documentación) · Criterios impactados: `1.1`, `1.8`, `1.10`, `3.1`, `3.2`, `3.10`*

- [ ] **[Integrante 1]:** Limpiar repositorio, verificar cero rutas absolutas, actualizar `renv::snapshot()` (o `sessionInfo()`), redactar `README.md` completo con instrucciones de descarga/ejecución y renderizar versión final de `reporte/proyecto_p7.html` (o `.pdf`).
- [ ] **[Integrante 4]:** Finalizar artículo en plantilla `llncs`: verificar resumen (150–250 palabras), 3–5 palabras clave, extensión $\le 10$ páginas totales y $\ge 8$ referencias en estilo Springer todas citadas en el texto.
- [ ] **[Integrante 2]:** Auditar cifra por cifra entre `output/cifras_articulo.csv`, el reporte Quarto y el PDF del artículo LNCS; verificar legibilidad de figuras y citas de tablas/figuras.
- [ ] **[Integrante 3]:** Terminar diapositivas de exposición (12 min: problema, $\ge 3$ antecedentes, datos, metodología/supuestos, herramientas, experimentos, resultados con IC, conclusiones y $\ge 2$ limitaciones) y preparar el bloque de demostración en vivo (5 min).
- [ ] **Equipo:** Actualizar `bitacora_ia.csv`.

---

### Día 8 — Jueves 3 de diciembre: Prueba en Máquina Limpia, Bitácora IA y Ensayo (Control #4)
*Etapa 9 (Auditoría y Ensayo) · Criterios impactados: `1.1`, `1.8`, `2.1`–`2.8`*

- [ ] **[Integrante 1] y [Integrante 2]:** Clonar el repositorio desde cero en una computadora distinta, abrir sesión limpia de R y ejecutar todo siguiendo únicamente el `README.md` hasta obtener 0 errores.
- [ ] **[Integrante 4]:** Consolidar y exportar la Bitácora de IA final (`bitacora_ia.pdf` y `.csv`) verificando los 7 campos obligatorios de la Tabla 5 en cada registro; dar revisión ortográfica y tipográfica final al artículo y diapositivas.
- [ ] **Todos (4):** Realizar ensayo general cronometrado de 25 minutos: **12 min** de exposición + **5 min** de demostración en vivo del código/Quarto + **8 min** de ronda de preguntas cruzadas individuales (regex, supuestos, línea base, sesgo de selección) para asegurar los 15 pts del Criterio `2.8`.

---

### Día 9 — Viernes 4 de diciembre: Entrega Oficial y Defensa del Proyecto
*Cierre Formal · Evaluación: $0.40\,C_1 + 0.25\,C_2 + 0.35\,C_3$*

- [ ] **[Integrante 1]:** Congelar versión final en GitHub (`tag v1.0-entrega`) y armar carpeta/ZIP de respaldo offline con: **(A)** código R, reporte Quarto `.qmd` + renderizado, `README.md`, datos/script de descarga y `renv.lock`/`sessionInfo()`; **(B)** diapositivas; **(C)** artículo LNCS (`.pdf` + fuentes `.tex`/`.bib`); **(D)** Bitácora de IA.
- [ ] **Todos (4):** Completar la Matriz Maestra de Auditoría (abajo), guardar copia en USB y dos laptops para la demo en vivo, y realizar la presentación y entrega oficial.

---

## ✅ Matriz Maestra de Trazabilidad (28 Criterios de Evaluación — Tabla 6)

*Marquen cada casilla únicamente cuando la evidencia verificable esté lista en el repositorio.*

### Checklist 1: Programa y Análisis ($C_1$ — 40% de la calificación)
- [ ] **1.1 Código ejecutable (15 pts):** Corre de principio a fin en sesión limpia siguiendo el `README.md`, sin errores ni rutas absolutas. *(Crítico: si falla, vale 0 y afecta 1.8 y 3.7).*
- [ ] **1.2 Fuentes de datos (5 pts):** Institución, URL, fecha de consulta y licencia de Kaggle documentadas; importación por código.
- [ ] **1.3 Calidad y preparación (12 pts):** Faltantes, duplicados e inconsistencias tratados y justificados; conteo $n$ antes y después de cada filtro; `stopifnot()`.
- [ ] **1.4 Análisis exploratorio (10 pts):** Estadísticos acordes al sesgo (mediana/RIQ), frecuencias, Pearson/Spearman, atípicos ($1.5 \times \text{RIQ}$) y gráficas interpretadas.
- [ ] **1.5 Selección de métodos (10 pts):** Cada método vinculado a la pregunta de investigación, con supuestos enunciados y verificados.
- [ ] **1.6 Implementación correcta (12 pts):** Sin errores conceptuales (regex, transformación logarítmica, partición sin fuga de información, pruebas adecuadas).
- [ ] **1.7 Experimentación (10 pts):** $\ge 2$ escenarios/análisis de sensibilidad (por categoría + videos repetidos) comparados contra línea base + corrección de Holm.
- [ ] **1.8 Reproducibilidad (10 pts):** Semillas fijadas (`set.seed()`), versiones de paquetes (`renv.lock`/`sessionInfo()`) y cifras del artículo 100% reproducidas.
- [ ] **1.9 Interpretación (8 pts):** Resultados reportados con IC, tamaño del efecto o métricas; limitaciones y sesgo de selección explícitos.
- [ ] **1.10 Organización y documentación (8 pts):** Carpetas limpias, scripts ordenados, reporte Quarto renderizado, `README.md`, comentarios y funciones propias.

### Checklist 2: Presentación ($C_2$ — 25% de la calificación)
- [ ] **2.1 Claridad del problema (10 pts):** Problema, pregunta y objetivo enunciados explícitamente.
- [ ] **2.2 Fundamentación científica (10 pts):** $\ge 3$ antecedentes citados en diapositivas que sustentan la relevancia.
- [ ] **2.3 Justificación de datos (10 pts):** Fuente Kaggle México, unidad de observación, tamaño $n$, periodo y limitaciones.
- [ ] **2.4 Explicación metodológica (15 pts):** Por qué cada método responde a la pregunta y cuáles son sus supuestos.
- [ ] **2.5 Demostración del programa (15 pts):** Ejecución en vivo ($\le 5$ min) que reproduce al menos un resultado clave sin fallos.
- [ ] **2.6 Interpretación de resultados (15 pts):** Magnitud, incertidumbre (IC) y significado práctico sin confundir correlación con causalidad.
- [ ] **2.7 Conclusiones y limitaciones (10 pts):** La conclusión responde la pregunta inicial y presenta $\ge 2$ limitaciones explícitas.
- [ ] **2.8 Dominio individual (15 pts — Individual):** Cada integrante responde correctamente preguntas sobre código, métodos o resultados.

### Checklist 3: Artículo Springer LNCS ($C_3$ — 35% de la calificación)
- [ ] **3.1 Formato LNCS (8 pts):** Plantilla `llncs`, $\le 10$ páginas totales, tablas y figuras legibles y referidas en el texto.
- [ ] **3.2 Resumen e introducción (10 pts):** Resumen de 150–250 palabras (problema, datos, método, hallazgo) + 3–5 palabras clave.
- [ ] **3.3 Planteamiento del problema (10 pts):** Problema delimitado, pregunta, objetivo y contribución.
- [ ] **3.4 Trabajos relacionados (10 pts):** $\ge 6$ fuentes pertinentes sintetizadas y comparadas (no solo enumeradas).
- [ ] **3.5 Datos y metodología (12 pts):** Fuentes, preparación, variables y métodos descritos con detalle suficiente para replicar.
- [ ] **3.6 Análisis estadístico (12 pts):** Exploración y métodos correctos; supuestos y métricas justificados.
- [ ] **3.7 Resultados y discusión (15 pts):** Resultados con IC o métricas; contraste explícito con trabajos relacionados.
- [ ] **3.8 Limitaciones (8 pts):** Amenazas a la validez interna, externa y de los datos (sesgo de selección).
- [ ] **3.9 Conclusiones (7 pts):** Responden la pregunta de investigación y plantean trabajo futuro concreto.
- [ ] **3.10 Referencias (8 pts):** $\ge 8$ referencias en estilo Springer, todas citadas en el cuerpo del artículo.