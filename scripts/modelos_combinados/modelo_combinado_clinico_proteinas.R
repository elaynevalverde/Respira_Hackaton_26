# Modelo combinado: clínica basal + proteínas
library(glmnet)

set.seed(20261002)

ruta_desarrollo <- "analisis_variacion/control_calidad/variacion_46942988/desarrollo.rds"
ruta_evaluacion <- "analisis_variacion/control_calidad/variacion_46942988/evaluacion_reservada.rds"
salida <- file.path("modelos_combinados", paste0("combinado_", Sys.getenv("SLURM_JOB_ID")))

dir.create(salida, recursive = TRUE, showWarnings = FALSE)

desarrollo <- as.data.frame(readRDS(ruta_desarrollo))
evaluacion <- as.data.frame(readRDS(ruta_evaluacion))

# Outcome: empeoramiento fisiológico durante el seguimiento
crear_outcome <- function(dat) {
  delta_dlco <- dat$dlco_v2 - dat$dlco_basal
  as.integer(dat$delta_fvc <= -5 | delta_dlco <= -10)
}

y_desarrollo <- crear_outcome(desarrollo)
y_evaluacion <- crear_outcome(evaluacion)

# Fijamos niveles para que ambos conjuntos codifiquen igual sexo y patrón TC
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

# Proteínas basales
proteinas <- grep("^NPX_", names(desarrollo), value = TRUE)

Xprot_desarrollo <- as.matrix(desarrollo[, proteinas])
Xprot_evaluacion <- as.matrix(evaluacion[, proteinas])
storage.mode(Xprot_desarrollo) <- "double"
storage.mode(Xprot_evaluacion) <- "double"

# Imputación: medianas calculadas solo con desarrollo
medianas <- apply(Xprot_desarrollo, 2, median, na.rm = TRUE)

for (j in seq_len(ncol(Xprot_desarrollo))) {
  Xprot_desarrollo[is.na(Xprot_desarrollo[, j]), j] <- medianas[j]
  Xprot_evaluacion[is.na(Xprot_evaluacion[, j]), j] <- medianas[j]
}

# Matriz final: primero clínica, después proteínas
X_desarrollo <- cbind(Xclin_desarrollo, Xprot_desarrollo)
X_evaluacion <- cbind(Xclin_evaluacion, Xprot_evaluacion)

# Las variables clínicas permanecen en el modelo.
# LASSO penaliza y selecciona solamente proteínas.
penalizacion <- c(
  rep(0, ncol(Xclin_desarrollo)),
  rep(1, ncol(Xprot_desarrollo))
)

# Validación cruzada estratificada de 5 grupos
foldid <- integer(length(y_desarrollo))
for (grupo in c(0, 1)) {
  indices <- which(y_desarrollo == grupo)
  foldid[indices] <- sample(rep(1:5, length.out = length(indices)))
}

modelo_cv <- cv.glmnet(
  x = X_desarrollo,
  y = y_desarrollo,
  family = "binomial",
  alpha = 1,
  penalty.factor = penalizacion,
  foldid = foldid,
  type.measure = "auc",
  standardize = TRUE,
  control = list(maxit = 100000)
)

lambda_final <- modelo_cv$lambda.1se

# Predicción reservada: estos 130 pacientes nunca se usaron para elegir proteínas
prob_evaluacion <- as.numeric(
  predict(modelo_cv, newx = X_evaluacion, s = lambda_final, type = "response")
)

auc_rangos <- function(y, prob) {
  n_positivos <- sum(y == 1)
  n_negativos <- sum(y == 0)
  rangos <- rank(prob, ties.method = "average")

  (sum(rangos[y == 1]) - n_positivos * (n_positivos + 1) / 2) /
    (n_positivos * n_negativos)
}

auc_evaluacion <- auc_rangos(y_evaluacion, prob_evaluacion)

# Coeficientes y proteínas retenidas
coeficientes <- as.matrix(coef(modelo_cv, s = lambda_final))
tabla_coeficientes <- data.frame(
  variable = rownames(coeficientes),
  coeficiente = as.numeric(coeficientes[, 1]),
  row.names = NULL
)

tabla_no_cero <- subset(
  tabla_coeficientes,
  variable != "(Intercept)" & coeficiente != 0
)

proteinas_firma <- subset(tabla_no_cero, grepl("^NPX_", variable))

write.table(
  tabla_no_cero,
  file.path(salida, "variables_retenidas.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

write.table(
  proteinas_firma,
  file.path(salida, "proteinas_adicionales.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

write.table(
  data.frame(
    patient_id = evaluacion$patient_id,
    outcome_real = y_evaluacion,
    probabilidad_empeoramiento = prob_evaluacion
  ),
  file.path(salida, "predicciones_evaluacion.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

sink(file.path(salida, "resumen_combinado.txt"))
cat("Pacientes de desarrollo:", nrow(desarrollo), "\n")
cat("Pacientes de evaluación reservada:", nrow(evaluacion), "\n\n")

cat("Variables clínicas mantenidas en el modelo:\n")
cat("age, sex, cigarette_packs_year, bmi, ct_pattern, fvc_basal, dlco_basal\n\n")

cat("Proteínas candidatas de entrada:", length(proteinas), "\n")
cat("Proteínas retenidas por LASSO:", nrow(proteinas_firma), "\n\n")

cat("Lambda final (lambda.1se):", lambda_final, "\n")
cat("AUC de validación cruzada:", modelo_cv$cvm[which.min(abs(modelo_cv$lambda - lambda_final))], "\n")
cat("AUC en evaluación reservada:", auc_evaluacion, "\n")
sink()

cat("Resultados guardados en:", salida, "\n")
