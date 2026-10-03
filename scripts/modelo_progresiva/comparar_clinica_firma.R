# Comparación justa: clínica basal vs clínica basal + firma proteómica

ruta_desarrollo <- "analisis_variacion/control_calidad/variacion_46942988/desarrollo.rds"
ruta_evaluacion <- "analisis_variacion/control_calidad/variacion_46942988/evaluacion_reservada.rds"
salida <- file.path("modelo_progresiva", paste0("comparacion_", Sys.getenv("SLURM_JOB_ID")))

dir.create(salida, recursive = TRUE, showWarnings = FALSE)

desarrollo <- as.data.frame(readRDS(ruta_desarrollo))
evaluacion <- as.data.frame(readRDS(ruta_evaluacion))

y_desarrollo <- as.integer(desarrollo$clinic_group == "Progressive_ILA")
y_evaluacion <- as.integer(evaluacion$clinic_group == "Progressive_ILA")

firma <- c(
  "NPX_PTX3",
  "NPX_POSTN",
  "NPX_GDF15",
  "NPX_SFTPD",
  "NPX_WFDC2"
)

preparar_clinica <- function(dat) {
  dat$sex <- factor(dat$sex, levels = c("H", "M"))
  dat$ct_pattern <- factor(
    dat$ct_pattern,
    levels = c("No_ILA", "Non_fibrotic_ILA", "Fibrotic_ILA",
               "Probable_UIP", "Definite_UIP")
  )

  matriz <- model.matrix(
    ~ age + sex + cigarette_packs_year + bmi + ct_pattern +
      fvc_basal + dlco_basal,
    data = dat
  )

  matriz[, colnames(matriz) != "(Intercept)", drop = FALSE]
}

Xclin_desarrollo <- preparar_clinica(desarrollo)
Xclin_evaluacion <- preparar_clinica(evaluacion)

Xfirma_desarrollo <- as.matrix(desarrollo[, firma])
Xfirma_evaluacion <- as.matrix(evaluacion[, firma])
storage.mode(Xfirma_desarrollo) <- "double"
storage.mode(Xfirma_evaluacion) <- "double"

# Medianas calculadas solo en desarrollo
medianas <- apply(Xfirma_desarrollo, 2, median, na.rm = TRUE)

for (j in seq_len(ncol(Xfirma_desarrollo))) {
  Xfirma_desarrollo[is.na(Xfirma_desarrollo[, j]), j] <- medianas[j]
  Xfirma_evaluacion[is.na(Xfirma_evaluacion[, j]), j] <- medianas[j]
}

auc_rangos <- function(y, prob) {
  n1 <- sum(y == 1)
  n0 <- sum(y == 0)
  rangos <- rank(prob, ties.method = "average")
  (sum(rangos[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

# Modelo clínico
datos_clinicos_desarrollo <- data.frame(y = y_desarrollo, Xclin_desarrollo)
modelo_clinico <- glm(y ~ ., family = binomial(), data = datos_clinicos_desarrollo)

prob_clinica <- as.numeric(
  predict(
    modelo_clinico,
    newdata = data.frame(Xclin_evaluacion),
    type = "response"
  )
)

# Modelo: clínica + firma proteómica
datos_combinados_desarrollo <- data.frame(
  y = y_desarrollo,
  Xclin_desarrollo,
  Xfirma_desarrollo
)

modelo_combinado <- glm(
  y ~ .,
  family = binomial(),
  data = datos_combinados_desarrollo
)

prob_combinada <- as.numeric(
  predict(
    modelo_combinado,
    newdata = data.frame(Xclin_evaluacion, Xfirma_evaluacion),
    type = "response"
  )
)

auc_clinica <- auc_rangos(y_evaluacion, prob_clinica)
auc_combinada <- auc_rangos(y_evaluacion, prob_combinada)

write.table(
  data.frame(
    patient_id = evaluacion$patient_id,
    outcome_real = y_evaluacion,
    probabilidad_clinica = prob_clinica,
    probabilidad_clinica_mas_firma = prob_combinada
  ),
  file.path(salida, "predicciones_evaluacion.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

write.table(
  data.frame(
    variable = names(coef(modelo_combinado)),
    coeficiente = as.numeric(coef(modelo_combinado))
  ),
  file.path(salida, "coeficientes_clinica_mas_firma.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

sink(file.path(salida, "resumen_comparacion.txt"))
cat("Outcome: 1 = Progressive_ILA; 0 = otros grupos ILA\n")
cat("Pacientes de desarrollo:", nrow(desarrollo), "\n")
cat("Pacientes de evaluación reservada:", nrow(evaluacion), "\n\n")
cat("Firma:", paste(firma, collapse = ", "), "\n\n")
cat("AUC clínica basal:", auc_clinica, "\n")
cat("AUC clínica basal + firma:", auc_combinada, "\n")
cat("Cambio de AUC:", auc_combinada - auc_clinica, "\n")
sink()
