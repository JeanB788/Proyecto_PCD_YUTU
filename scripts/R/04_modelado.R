library(tidyverse)

suppressPackageStartupMessages(library(tidyverse))

message("Inicio de 04_modelado.R")

datos_unidos <- read_rds("data/processed/01_crudo_unido.rds")
titulos <- read_rds("data/processed/02_caracteristicas_titulos.rds")


