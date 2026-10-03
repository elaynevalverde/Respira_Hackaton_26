ruta_desarrollo <- "analisis_variacion/control_calidad/variacion_46942988/desarrollo.rds"
ruta_evaluacion <- "analisis_variacion/control_calidad/variacion_46942988/evaluacion_reservada.rds"

desarrollo <- readRDS(ruta_desarrollo)
evaluacion <- readRDS(ruta_evaluacion)

crear_outcome_funcional <- function(datos) {
  delta_dlco <- datos$dlco_v2 - datos$dlco_basal

  as.integer(
    datos$delta_fvc <= -5 |
    delta_dlco <= -10
  )
}

desarrollo$empeoramiento_funcional <- crear_outcome_funcional(desarrollo)
evaluacion$empeoramiento_funcional <- crear_outcome_funcional(evaluacion)

stopifnot(
  !anyNA(desarrollo$empeoramiento_funcional),
  !anyNA(evaluacion$empeoramiento_funcional)
)

# Mantener las mismas categorías en entrenamiento y evaluación.
niveles_sexo <- c("H", "M")
niveles_tc <- c(
  "No_ILA",
  "Non_fibrotic_ILA",
  "Fibrotic_ILA",
  "Probable_UIP",
  "Definite_UIP"
)

desarrollo$sex <- factor(desarrollo$sex, levels = niveles_sexo)
evaluacion$sex <- factor(evaluacion$sex, levels = niveles_sexo)

desarrollo$ct_pattern <- factor(desarrollo$ct_pattern, levels = niveles_tc)
evaluacion$ct_pattern <- factor(evaluacion$ct_pattern, levels = niveles_tc)

variables_clinicas <- c(
  "age",
  "sex",
  "cigarette_packs_year",
  "bmi",
  "ct_pattern",
  "fvc_basal",
  "dlco_basal"
)

stopifnot(
  !anyNA(desarrollo[, variables_clinicas]),
  !anyNA(evaluacion[, variables_clinicas])
)

modelo_clinico <- glm(
  empeoramiento_funcional ~
    age +
    sex +
    cigarette_packs_year +
    bmi +
    ct_pattern +
    fvc_basal +
    dlco_basal,
  data = desarrollo,
  family = binomial()
)

probabilidad_evaluacion <- predict(
  modelo_clinico,
  newdata = evaluacion,
  type = "response"
)

calcular_auc <- function(y, probabilidades) {
  n_positivos <- sum(y == 1)
  n_negativos <- sum(y == 0)

  rangos <- rank(probabilidades, ties.method = "average")

  (
    sum(rangos[y == 1]) - n_positivos * (n_positivos + 1) / 2
  ) / (n_positivos * n_negativos)
}

auc_evaluacion <- calcular_auc(
  evaluacion$empeoramiento_funcional,
  probabilidad_evaluacion
)

id_trabajo <- Sys.getenv(
  "SLURM_JOB_ID",
  unset = format(Sys.time(), "%Y%m%d_%H%M%S")
)

salida <- file.path(
  "modelos_clinicos",
  paste0("clinico_basal_", id_trabajo)
)

dir.create(salida, recursive = TRUE)

write.table(
  as.data.frame(summary(modelo_clinico)$coefficients),
  file.path(salida, "coeficientes_modelo_clinico.tsv"),
  sep = "\t",
  quote = FALSE,
  col.names = NA
)

write.table(
  data.frame(
    patient_id = evaluacion$patient_id,
    clinic_group = evaluacion$clinic_group,
    empeoramiento_funcional = evaluacion$empeoramiento_funcional,
    probabilidad_predicha = probabilidad_evaluacion
  ),
  file.path(salida, "predicciones_evaluacion.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

sink(file.path(salida, "resumen_modelo_clinico.txt"))

cat("Pacientes de desarrollo:", nrow(desarrollo), "\n")
cat("Pacientes de evaluación reservada:", nrow(evaluacion), "\n\n")

cat("Variables clínicas:\n")
cat(paste(variables_clinicas, collapse = ", "), "\n\n")

cat("AUC en evaluación reservada:", auc_evaluacion, "\n")

sink()

cat("Resultados guardados en:", normalizePath(salida), "\n")
