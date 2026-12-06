# Proyecto Final P7: Rasgos Textuales del Título y Popularidad de Videos en Tendencia (YouTube México)

Repositorio reproducible del proyecto final de investigación aplicada para la unidad de aprendizaje **Programación para Ciencia de Datos**.

* **Institución:** Unidad Profesional Interdisciplinaria de Ingeniería Campus Tlaxcala (UPIIT-IPN)
* **Programa:** Licenciatura en Ciencia de Datos (III semestre)
* **Docente:** Prof. Ricardo Ramos Aguilar
* **Equipo:**
  * Jean (`@JeanB788`) — Arquitectura y Reproducibilidad
  * Emmanuel (`@usuario-github-2`) — Datos, Limpieza y EDA
  * Pablo (`@puchidag`) — Métodos y Experimentación
  * Angel (`@angelivvanparedes-ai`) — Investigación y Artículo LNCS

---

## 1. Requisitos previos (en una computadora nueva)

Para reproducir el análisis de principio a fin en un equipo distinto, asegúrate de tener instalado:

1. **R** (versión `4.4.x` o superior) — [CRAN](https://cran.r-project.org/)
2. **RStudio / Posit** (recomendado para abrir el archivo `.Rproj`) — [Posit](https://posit.co/download/rstudio-desktop/)
3. **Quarto CLI** (versión `1.5` o superior, para renderizar el reporte) — [Quarto](https://quarto.org/docs/get-started/)
4. **Git** (opcional, si clonas el repositorio desde terminal) — [Git](https://git-scm.com/)
5. **Compilador de paquetes** *(solo si `renv` necesita compilar algún paquete desde fuente)*:
   * **Windows:** [Rtools](https://cran.r-project.org/bin/windows/Rtools/)
   * **Linux (Ubuntu/Debian):** `build-essential`, `libcurl4-openssl-dev`, `libssl-dev`, `libxml2-dev`
   * **macOS:** Xcode Command Line Tools (`xcode-select --install`)

---

## 2. Instrucciones de ejecución en sesión limpia

Sigue estos pasos exactamente en orden. Todo el proyecto utiliza **rutas relativas** gestionadas desde `Proyecto_PCD_YUTU.Rproj`, por lo que no debes modificar ningún `setwd()`.

### Paso 1: Obtener el repositorio
Clona el repositorio desde una terminal (o descárgalo como `.zip` y descomprímelo):

```bash
git clone https://github.com/JeanB788/Proyecto_PCD_YUTU.git
cd Proyecto_PCD_YUTU
```

> **Nota sobre los datos:** Los archivos crudos (`data/raw/MXvideos.csv` de 43.10 MB y `data/raw/MX_category_id.json` de 7.72 KB) pesan menos de 50 MB y ya vienen incluidos en el repositorio. Consulta el origen, licencia y diccionario completo en [`data/README_datos.md`](data/README_datos.md) y [`docs/variables.md`](docs/variables.md).

### Paso 2: Abrir el proyecto en RStudio
Haz doble clic en **`Proyecto_PCD_YUTU.Rproj`**. Esto iniciará una sesión limpia de R con el directorio de trabajo fijado automáticamente en la raíz del proyecto y activará `renv`.

### Paso 3: Restaurar el entorno de paquetes (`renv`)
En la consola de R, ejecuta los siguientes comandos para instalar las versiones exactas de todos los paquetes registrados en `renv.lock`:

```r
if (!requireNamespace("renv", quietly = TRUE)) install.packages("renv")
renv::restore()
```
*(Cuando `renv` solicite confirmación para instalar los paquetes, responde `Y`).*

### Paso 4: Ejecutar el flujo completo de análisis
Ejecuta los scripts en orden secuencial desde la consola de R para regenerar los archivos procesados (`.rds`), las figuras exploratorias y los resultados estadísticos:

```r
source("scripts/R/01_lectura_datos.R")
source("scripts/R/02_limpieza_datos.R")
source("scripts/R/03_analisis_exploratorio.R")
source("scripts/R/04_modelado.R")
```
*(Si posteriormente centralizan la ejecución en `scripts/R/05_main.R`, sustituye las cuatro líneas anteriores por `source("scripts/R/05_main.R")`).*

### Paso 5: Renderizar el reporte final en Quarto
Desde la terminal de RStudio (o la terminal del sistema ubicada en la raíz del proyecto), ejecuta:

```bash
quarto render reporte/reporte.qmd
```
Esto generará el documento final renderizado dentro de la carpeta `reporte/`.

---

## 3. Estructura del repositorio

```text
Proyecto_PCD_YUTU/
├── Proyecto_PCD_YUTU.Rproj        # Archivo de proyecto RStudio (ancla rutas relativas)
├── README.md                      # Instrucciones de instalación y reproducción
├── renv.lock                      # Registro exacto de versiones de paquetes de R
├── bitacora_ia.md                 # Registro obligatorio y transparente de uso de IA
├── data/
│   ├── README_datos.md            # Ficha técnica de fuentes, licencia y cobertura
│   ├── raw/                       # Datos originales sin modificar (Kaggle)
│   └── processed/                 # Datasets limpios e intermedios (.rds)
├── docs/
│   └── variables.md               # Operacionalización de variables y fórmulas
├── scripts/
│   └── R/
│       ├── 01_lectura_datos.R     # Importación y unión de MXvideos.csv y JSON
│       ├── 02_limpieza_datos.R    # Depuración, deduplicación y extracción textual
│       ├── 03_analisis_exploratorio.R # Estadística descriptiva y gráficas EDA
│       └── 04_modelado.R          # Pruebas estadísticas, modelado y validación
└── reporte/
    ├── reporte.qmd                # Código fuente del reporte reproducible en Quarto
    └── referencias.bib            # Bibliografía en formato BibTeX
```

---

## 4. Reproducibilidad y verificación rápida

* **Semillas aleatorias:** Todos los procedimientos que involucran aleatoriedad (remuestreo bootstrap y particiones de validación) fijan la semilla mediante `set.seed()` dentro de los scripts para garantizar que las cifras coincidan con el reporte y el artículo.
* **Solución de problemas comunes:**
  * *Error de ruta no encontrada:* Verifica en la consola de R con `getwd()` que estás ubicado en la raíz `Proyecto_PCD_YUTU/` (abriendo siempre desde el archivo `.Rproj`).
  * *Problemas de codificación de acentos/emojis en Windows:* Asegúrate de que RStudio esté configurado en UTF-8 (`Tools > Global Options > Code > Saving > Default text encoding: UTF-8`).
  * *Paquetes faltantes al renderizar Quarto:* Ejecuta `renv::status()` en R para confirmar que tu librería local está sincronizada con `renv.lock`.

---

## 5. Documentación y entregables relacionados

* **Documentación de datos:** [`data/README_datos.md`](data/README_datos.md)
* **Diccionario y operacionalización de variables:** [`docs/variables.md`](docs/variables.md)
* **Bitácora de uso de IA:** [`bitacora_ia.md`](bitacora_ia.md)
* **Reporte reproducible:** [`reporte/reporte.qmd`](reporte/reporte.qmd)
