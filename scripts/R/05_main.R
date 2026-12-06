# ==============================================================================
# 05_main.R: Preparación, auditoría de entorno y ejecución completa del pipeline
# Proyecto: Títulos y popularidad de videos (YouTube México)
# ==============================================================================

message("=== 05: Preparación y ejecución completa del proyecto ===")

# 1. Resolver la raíz del proyecto de forma portable -------------------------
localizar_raiz <- function() {
    args <- commandArgs(trailingOnly = FALSE)
    file_arg <- grep("^--file=", args, value = TRUE)

    candidatos <- character(0)
    if (length(file_arg) == 1L) {
        script_path <- normalizePath(
            sub("^--file=", "", file_arg),
            winslash = "/",
            mustWork = TRUE
        )
        candidatos <- c(
            candidatos,
            normalizePath(file.path(dirname(script_path), "..", ".."), winslash = "/", mustWork = FALSE),
            normalizePath(dirname(script_path), winslash = "/", mustWork = FALSE)
        )
    }

    directorio_actual <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
    candidatos <- c(candidatos, directorio_actual)

    # Si RStudio o el usuario inició R dentro de una subcarpeta, buscar hacia arriba.
    posible <- directorio_actual
    repetir <- TRUE
    while (repetir) {
        candidatos <- c(candidatos, posible)
        padre <- normalizePath(file.path(posible, ".."), winslash = "/", mustWork = TRUE)
        repetir <- !identical(
            normalizePath(posible, winslash = "/", mustWork = TRUE),
            normalizePath(padre, winslash = "/", mustWork = TRUE)
        )
        posible <- padre
    }
    candidatos <- unique(candidatos)

    for (ruta in candidatos) {
        if (file.exists(file.path(ruta, "scripts", "R", "01_lectura_datos.R"))) {
            return(ruta)
        }
    }

    stop(
        "No se pudo identificar la raíz del proyecto.\n",
        "Abre la carpeta raíz del repositorio o ejecuta: Rscript scripts/R/05_main.R",
        call. = FALSE
    )
}

project_root <- localizar_raiz()
setwd(project_root)
message("Raíz del proyecto: ", project_root)

# 2. Crear estructura de directorios con rutas relativas ---------------------
directorios <- c("data/raw", "data/processed", "reporte/figuras")
invisible(lapply(directorios, dir.create, recursive = TRUE, showWarnings = FALSE))

# 3. Verificar renv (si existe renv.lock) y registrar estado -----------------
estado_renv <- "renv.lock no presente en la raíz del proyecto."
if (file.exists("renv.lock")) {
    if (!requireNamespace("renv", quietly = TRUE)) {
        stop(
            "Existe renv.lock pero el paquete 'renv' no está instalado.\n",
            "Instálalo con install.packages('renv') y ejecuta renv::restore().",
            call. = FALSE
        )
    }

    estado_renv <- tryCatch(
        capture.output(renv::status()),
        error = function(e) paste("Error al consultar renv::status():", conditionMessage(e))
    )

    renv_desincronizado <- any(grepl(
        "in an inconsistent state|out of sync|not synchronized|fuera de sincron",
        estado_renv,
        ignore.case = TRUE
    ))

    if (renv_desincronizado) {
        warning(
            "renv reporta dependencias fuera de sincronía. ",
            "Ejecuta renv::restore() si ocurre algún error de versiones.",
            call. = FALSE
        )
    }
}

# 4. Comprobar paquetes requeridos en las etapas 01-04 y reporte -------------
paquetes_requeridos <- c(
    "tidyverse", "jsonlite", "lubridate", "scales", "broom",
    "sandwich", "lmtest", "car", "MASS", "rstatix"
)

paquetes_faltantes <- paquetes_requeridos[
    !vapply(paquetes_requeridos, requireNamespace, logical(1), quietly = TRUE)
]

if (length(paquetes_faltantes) > 0L) {
    stop(
        "Faltan paquetes requeridos: ", paste(paquetes_faltantes, collapse = ", "),
        "\nEjecuta renv::restore() (o install.packages) antes de correr el proyecto.",
        call. = FALSE
    )
}

# 5. Validar insumos crudos y documentar metadatos de fuente -----------------
archivos_raw <- c(
    "data/raw/MXvideos.csv",
    "data/raw/MX_category_id.json"
)
archivos_faltantes <- archivos_raw[!file.exists(archivos_raw)]

if (length(archivos_faltantes) > 0L) {
    stop(
        "Faltan insumos en data/raw/: ", paste(archivos_faltantes, collapse = ", "),
        "\nDescárgalos desde https://www.kaggle.com/datasets/datasnaek/youtube-new",
        call. = FALSE
    )
}

tamanos_raw <- file.info(archivos_raw)$size
if (anyNA(tamanos_raw) || any(tamanos_raw <= 0)) {
    stop(
        "Los archivos crudos existen, pero alguno está vacío o no se puede leer.",
        call. = FALSE
    )
}

fuente <- c(
    "Fuente: Trending YouTube Video Statistics (México)",
    "URL: https://www.kaggle.com/datasets/datasnaek/youtube-new",
    "Licencia documentada: CC0: Public Domain",
    "Fecha de consulta documentada: 2026-11-26"
)

message(paste(fuente, collapse = "\n"))
message("Insumos crudos validados: ", paste(archivos_raw, collapse = ", "))

# 6. Validar scripts del flujo (01 a 04) -------------------------------------
ruta_script_03 <- if (file.exists("scripts/R/03_analisis_exploratorio.R")) {
    "scripts/R/03_analisis_exploratorio.R"
} else if (file.exists("scripts/R/03_eda.R")) {
    "scripts/R/03_eda.R"
} else {
    "scripts/R/03_analisis_exploratorio.R"
}

scripts_pipeline <- c(
    "scripts/R/01_lectura_datos.R",
    "scripts/R/02_limpieza_datos.R",
    ruta_script_03,
    "scripts/R/04_modelado.R"
)

scripts_faltantes <- scripts_pipeline[!file.exists(scripts_pipeline)]
if (length(scripts_faltantes) > 0L) {
    stop(
        "Faltan scripts del flujo: ", paste(scripts_faltantes, collapse = ", "),
        call. = FALSE
    )
}

# 7. Función de auditoría de sesión (inicial y final) ------------------------
registrar_sesion <- function(estado_pipeline = "INICIO") {
    writeLines(
        c(
            paste0("Estado del pipeline: ", estado_pipeline),
            paste0("Marca de tiempo: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
            paste0("Sistema operativo: ", Sys.info()[["sysname"]], " ", Sys.info()[["release"]]),
            "",
            fuente,
            "",
            "Estado de renv::status():",
            estado_renv,
            "",
            capture.output(sessionInfo())
        ),
        "data/processed/00_session_info.txt"
    )
}

registrar_sesion("INICIO")

# 8. Ejecutar etapas 01 -> 04 en entornos aislados con medición de tiempo ----
t_inicio_total <- proc.time()

for (script in scripts_pipeline) {
    message("\n>>> Ejecutando ", script, " ...")
    t0 <- proc.time()
    sys.source(script, envir = new.env(parent = globalenv()), chdir = FALSE)
    dt <- round((proc.time() - t0)[["elapsed"]], 2)
    message("<<< Completado ", script, " (", dt, " s)")
}

# 9. Renderizar reporte Quarto (si existe reporte/reporte.qmd) ----------------
reporte_qmd <- file.path("reporte", "reporte.qmd")
if (file.exists(reporte_qmd)) {
    quarto_bin <- Sys.which("quarto")
    if (!nzchar(quarto_bin)) {
        warning(
            "Los scripts 01-04 finalizaron bien, pero no se encontró 'quarto' en PATH ",
            "para compilar ", reporte_qmd, ".",
            call. = FALSE
        )
    } else {
        message("\n>>> Renderizando ", reporte_qmd, " a HTML ...")
        estado_render <- system2(
            quarto_bin,
            args = c("render", reporte_qmd, "--to", "html")
        )
        if (!identical(as.integer(estado_render), 0L)) {
            stop("Quarto terminó con código ", estado_render, ".", call. = FALSE)
        }
    }
} else {
    message(
        "\nNota: No se encontró ", reporte_qmd,
        ". Se omitió el renderizado de Quarto (las tablas y figuras ya están listas)."
    )
}

registrar_sesion("COMPLETADO")
tiempo_total <- round((proc.time() - t_inicio_total)[["elapsed"]], 2)
message("\n=== Flujo completo en ", tiempo_total, " s. Revisa data/processed/ y reporte/figuras/ ===")
