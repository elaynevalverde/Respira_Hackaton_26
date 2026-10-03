if (!requireNamespace("glmnet", quietly = TRUE)) {
  stop("Falta el paquete glmnet. No instales nada todavía; revisaremos cómo cargarlo.")
}

library(glmnet)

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

y_desarrollo <- crear_outcome_funcional(desarrollo)
y_evaluacion <- crear_outcome_funcional(evaluacion)

if (anyNA(y_desarrollo) || anyNA(y_evaluacion)) {
  stop("Hay valores ausentes en el outcome funcional.")
}

proteinas <- grep("^NPX_", names(desarrollo), value = TRUE)

X_desarrollo <- as.matrix(desarrollo[, proteinas])
X_evaluacion <- as.matrix(evaluacion[, proteinas])

storage.mode(X_desarrollo) <- "double"
storage.mode(X_evaluacion) <- "double"

# Mediana calculada solo en desarrollo y aplicada a ambos conjuntos.
medianas <- apply(X_desarrollo, 2, median, na.rm = TRUE)

for (j in seq_len(ncol(X_desarrollo))) {
  X_desarrollo[is.na(X_desarrollo[, j]), j] <- medianas[j]
  X_evaluacion[is.na(X_evaluacion[, j]), j] <- medianas[j]
}

# Cinco particiones con proporción similar de empeoramiento/no empeoramiento.
set.seed(20261002)

crear_folds_estratificados <- function(y, k = 5) {
  folds <- integer(length(y))

  for (clase in sort(unique(y))) {
    posiciones <- which(y == clase)
    folds[posiciones] <- sample(rep(seq_len(k), length.out = length(posiciones)))
  }

  folds
}

foldid <- crear_folds_estratificados(y_desarrollo, k = 5)

modelo_lasso <- cv.glmnet(
  x = X_desarrollo,
  y = y_desarrollo,
  family = "binomial",
  alpha = 1,
  type.measure = "auc",
  foldid = foldid,
  standardize = TRUE,
  control = list(maxit = 100000)
)

lambda_final <- modelo_lasso$lambda.1se

coeficientes <- as.matrix(
  coef(modelo_lasso, s = lambda_final)
)

firma <- data.frame(
  variable = rownames(coeficientes),
  coeficiente = as.numeric(coeficientes[, 1]),
  row.names = NULL
)

firma <- firma[firma$coeficiente != 0, ]
firma_proteinas <- firma[grepl("^NPX_", firma$variable), ]

probabilidad_evaluacion <- as.numeric(
  predict(
    modelo_lasso,
    newx = X_evaluacion,
    s = lambda_final,
    type = "response"
  )
)

calcular_auc <- function(y, probabilidades) {
  n_positivos <- sum(y == 1)
  n_negativos <- sum(y == 0)

  if (n_positivos == 0 || n_negativos == 0) {
    return(NA_real_)
  }

  rangos <- rank(probabilidades, ties.method = "average")

  (
    sum(rangos[y == 1]) - n_positivos * (n_positivos + 1) / 2
  ) / (n_positivos * n_negativos)
}

auc_evaluacion <- calcular_auc(
  y_evaluacion,
  probabilidad_evaluacion
)

id_trabajo <- Sys.getenv(
  "SLURM_JOB_ID",
  unset = format(Sys.time(), "%Y%m%d_%H%M%S")
)

salida <- file.path(
  "modelos_lasso",
  paste0("lasso_funcional_", id_trabajo)
)

dir.create(salida, recursive = TRUE)

write.table(
  firma,
  file.path(salida, "firma_completa_lambda_1se.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

write.table(
  firma_proteinas,
  file.path(salida, "proteinas_firma_lambda_1se.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

write.table(
  data.frame(
    patient_id = evaluacion$patient_id,
    clinic_group = evaluacion$clinic_group,
    empeoramiento_funcional = y_evaluacion,
    probabilidad_predicha = probabilidad_evaluacion
  ),
  file.path(salida, "predicciones_evaluacion.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

if (FALSE) {
png(
  file.path(salida, "validacion_cruzada_lasso.png"),
  width = 1600,
  height = 1200,
  res = 180
)
plot(modelo_lasso)
dev.off()
}

indice_lambda <- which.min(
  abs(modelo_lasso$lambda - modelo_lasso$lambda.1se)
)

sink(file.path(salida, "resumen_modelo.txt"))

cat("Pacientes de desarrollo:", nrow(desarrollo), "\n")
cat("Pacientes de evaluación reservada:", nrow(evaluacion), "\n")
cat("Proteínas de entrada:", length(proteinas), "\n\n")

cat("Outcome funcional en desarrollo:\n")
print(table(y_desarrollo))

cat("\nOutcome funcional en evaluación:\n")
print(table(y_evaluacion))

cat("\nHiperparámetros:\n")
cat("family = binomial\n")
cat("alpha = 1 (LASSO)\n")
cat("type.measure = auc\n")
cat("Número de folds = 5\n")
cat("standardize = TRUE\n")
cat("Lambda final = lambda.1se\n")
cat("lambda.1se =", modelo_lasso$lambda.1se, "\n")
cat("AUC validación cruzada en lambda.1se =",
    modelo_lasso$cvm[indice_lambda], "\n")

cat("\nProteínas seleccionadas:",
    nrow(firma_proteinas), "\n")

cat("AUC en evaluación reservada:",
    auc_evaluacion, "\n")

sink()

cat("Resultados guardados en:", normalizePath(salida), "\n")
