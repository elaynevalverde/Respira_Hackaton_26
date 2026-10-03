# Firma proteómica basal para Progressive_ILA
# Solo pacientes con ILA; sin variables de seguimiento.

library(glmnet)

set.seed(20261002)

ruta_desarrollo <- "analisis_variacion/control_calidad/variacion_46942988/desarrollo.rds"
ruta_evaluacion <- "analisis_variacion/control_calidad/variacion_46942988/evaluacion_reservada.rds"
salida <- file.path("modelo_progresiva", paste0("progresiva_", Sys.getenv("SLURM_JOB_ID")))

dir.create(salida, recursive = TRUE, showWarnings = FALSE)

desarrollo <- as.data.frame(readRDS(ruta_desarrollo))
evaluacion <- as.data.frame(readRDS(ruta_evaluacion))

# y: 1 = Progressive_ILA; 0 = los otros dos grupos de ILA
crear_y <- function(dat) {
  as.integer(dat$clinic_group == "Progressive_ILA")
}

y_desarrollo <- crear_y(desarrollo)
y_evaluacion <- crear_y(evaluacion)

cat("Desarrollo:\n")
print(table(desarrollo$clinic_group))
cat("\nEvaluación reservada:\n")
print(table(evaluacion$clinic_group))

# X: únicamente proteínas NPX basales
proteinas <- grep("^NPX_", names(desarrollo), value = TRUE)

X_desarrollo <- as.matrix(desarrollo[, proteinas])
X_evaluacion <- as.matrix(evaluacion[, proteinas])
storage.mode(X_desarrollo) <- "double"
storage.mode(X_evaluacion) <- "double"

# Imputación con la mediana de desarrollo.
# Las 130 personas reservadas no intervienen en el cálculo.
medianas <- apply(X_desarrollo, 2, median, na.rm = TRUE)

for (j in seq_len(ncol(X_desarrollo))) {
  X_desarrollo[is.na(X_desarrollo[, j]), j] <- medianas[j]
  X_evaluacion[is.na(X_evaluacion[, j]), j] <- medianas[j]
}

# Cribado descriptivo: asociación de cada proteína ajustada por edad, sexo y tabaco.
# No decide qué proteínas entran al elastic net.
sexo <- factor(desarrollo$sex, levels = c("H", "M"))
cribado <- data.frame(
  proteina = proteinas,
  beta = NA_real_,
  p_valor = NA_real_
)

for (j in seq_along(proteinas)) {
  temporal <- data.frame(
    y = y_desarrollo,
    proteina = X_desarrollo[, j],
    age = desarrollo$age,
    sex = sexo,
    cigarette_packs_year = desarrollo$cigarette_packs_year
  )

  ajuste <- tryCatch(
    glm(y ~ proteina + age + sex + cigarette_packs_year,
        family = binomial(), data = temporal),
    error = function(e) NULL
  )

  if (!is.null(ajuste)) {
    tabla <- coef(summary(ajuste))
    if ("proteina" %in% rownames(tabla)) {
      cribado$beta[j] <- tabla["proteina", "Estimate"]
      cribado$p_valor[j] <- tabla["proteina", "Pr(>|z|)"]
    }
  }
}

cribado$fdr_bh <- p.adjust(cribado$p_valor, method = "BH")
cribado <- cribado[order(cribado$fdr_bh, cribado$p_valor), ]

write.table(
  cribado,
  file.path(salida, "cribado_proteinas_ajustado.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

# Cinco grupos estratificados para validación cruzada
foldid <- integer(length(y_desarrollo))

for (grupo in c(0, 1)) {
  indices <- which(y_desarrollo == grupo)
  foldid[indices] <- sample(rep(1:5, length.out = length(indices)))
}

# Probamos varios valores de alpha:
# 1 = LASSO puro; valores menores = elastic net.
alphas <- c(1, 0.75, 0.50, 0.25)
modelos <- vector("list", length(alphas))
auc_cv_1se <- numeric(length(alphas))

for (i in seq_along(alphas)) {
  modelos[[i]] <- cv.glmnet(
    x = X_desarrollo,
    y = y_desarrollo,
    family = "binomial",
    alpha = alphas[i],
    foldid = foldid,
    type.measure = "auc",
    standardize = TRUE,
    control = list(maxit = 100000)
  )

  posicion_1se <- which.min(abs(modelos[[i]]$lambda - modelos[[i]]$lambda.1se))
  auc_cv_1se[i] <- modelos[[i]]$cvm[posicion_1se]
}

# Elegimos el alpha con mejor AUC de validación cruzada,
# usando lambda.1se para priorizar una firma más simple.
indice_final <- which.max(auc_cv_1se)
alpha_final <- alphas[indice_final]
modelo_final <- modelos[[indice_final]]
lambda_final <- modelo_final$lambda.1se

# Proteínas retenidas por el elastic net completo
coeficientes <- as.matrix(coef(modelo_final, s = lambda_final))
tabla_coeficientes <- data.frame(
  variable = rownames(coeficientes),
  coeficiente = as.numeric(coeficientes[, 1]),
  row.names = NULL
)

proteinas_elastic <- subset(
  tabla_coeficientes,
  variable != "(Intercept)" & coeficiente != 0
)

write.table(
  proteinas_elastic,
  file.path(salida, "proteinas_elastic_net.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

# Estabilidad: 50 remuestreos del conjunto de desarrollo.
# En cada uno se vuelve a ajustar el elastic net.
B <- 50
conteo_seleccion <- setNames(rep(0, length(proteinas)), proteinas)

for (b in seq_len(B)) {
  idx0 <- sample(which(y_desarrollo == 0), sum(y_desarrollo == 0), replace = TRUE)
  idx1 <- sample(which(y_desarrollo == 1), sum(y_desarrollo == 1), replace = TRUE)
  indices_bootstrap <- c(idx0, idx1)

  y_bootstrap <- y_desarrollo[indices_bootstrap]

  fold_bootstrap <- integer(length(y_bootstrap))
  for (grupo in c(0, 1)) {
    indices_grupo <- which(y_bootstrap == grupo)
    fold_bootstrap[indices_grupo] <-
      sample(rep(1:5, length.out = length(indices_grupo)))
  }

  modelo_bootstrap <- cv.glmnet(
    x = X_desarrollo[indices_bootstrap, , drop = FALSE],
    y = y_bootstrap,
    family = "binomial",
    alpha = alpha_final,
    foldid = fold_bootstrap,
    type.measure = "auc",
    standardize = TRUE,
    control = list(maxit = 100000)
  )

  coefs_bootstrap <- as.matrix(
    coef(modelo_bootstrap, s = modelo_bootstrap$lambda.1se)
  )

  elegidas <- rownames(coefs_bootstrap)[
    coefs_bootstrap[, 1] != 0 &
      rownames(coefs_bootstrap) != "(Intercept)"
  ]

  conteo_seleccion[elegidas] <- conteo_seleccion[elegidas] + 1
}

estabilidad <- data.frame(
  proteina = names(conteo_seleccion),
  veces_seleccionada = as.integer(conteo_seleccion),
  frecuencia = as.numeric(conteo_seleccion / B),
  row.names = NULL
)

estabilidad <- estabilidad[order(-estabilidad$frecuencia), ]

write.table(
  estabilidad,
  file.path(salida, "estabilidad_seleccion.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

# Firma final: proteínas presentes en al menos 60 % de remuestreos.
# Máximo cinco para que pueda ser realista clínicamente.
firma <- subset(estabilidad, frecuencia >= 0.60)
firma <- head(firma, 5)

write.table(
  firma,
  file.path(salida, "firma_estable.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

auc_rangos <- function(y, prob) {
  n_positivos <- sum(y == 1)
  n_negativos <- sum(y == 0)
  rangos <- rank(prob, ties.method = "average")

  (sum(rangos[y == 1]) - n_positivos * (n_positivos + 1) / 2) /
    (n_positivos * n_negativos)
}

# Evaluación reservada del elastic net completo
prob_elastic <- as.numeric(
  predict(modelo_final, newx = X_evaluacion, s = lambda_final, type = "response")
)

auc_elastic <- auc_rangos(y_evaluacion, prob_elastic)

# Evaluación de la firma simplificada, si existen proteínas estables
auc_firma <- NA_real_

if (nrow(firma) > 0) {
  variables_firma <- firma$proteina

  datos_firma_desarrollo <- data.frame(
    y = y_desarrollo,
    X_desarrollo[, variables_firma, drop = FALSE]
  )

  modelo_firma <- glm(y ~ ., family = binomial(), data = datos_firma_desarrollo)

  prob_firma <- as.numeric(
    predict(
      modelo_firma,
      newdata = data.frame(X_evaluacion[, variables_firma, drop = FALSE]),
      type = "response"
    )
  )

  auc_firma <- auc_rangos(y_evaluacion, prob_firma)

  write.table(
    data.frame(
      patient_id = evaluacion$patient_id,
      outcome_real = y_evaluacion,
      probabilidad_elastic_net = prob_elastic,
      probabilidad_firma_estable = prob_firma
    ),
    file.path(salida, "predicciones_evaluacion.tsv"),
    sep = "\t", quote = FALSE, row.names = FALSE
  )
} else {
  write.table(
    data.frame(
      patient_id = evaluacion$patient_id,
      outcome_real = y_evaluacion,
      probabilidad_elastic_net = prob_elastic
    ),
    file.path(salida, "predicciones_evaluacion.tsv"),
    sep = "\t", quote = FALSE, row.names = FALSE
  )
}

resumen_alpha <- data.frame(
  alpha = alphas,
  auc_cv_lambda_1se = auc_cv_1se
)

write.table(
  resumen_alpha,
  file.path(salida, "comparacion_alpha.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

sink(file.path(salida, "resumen_modelo_progresiva.txt"))

cat("Pacientes de desarrollo:", nrow(desarrollo), "\n")
cat("Pacientes de evaluación reservada:", nrow(evaluacion), "\n\n")

cat("Outcome:\n")
cat("1 = Progressive_ILA\n")
cat("0 = Non_stable_fibrotic_ILA o Stable_fibrotic_ILA\n\n")

cat("Proteínas de entrada:", length(proteinas), "\n\n")

cat("Comparación de alpha:\n")
print(resumen_alpha, row.names = FALSE)

cat("\nAlpha final:", alpha_final, "\n")
cat("Lambda final (lambda.1se):", lambda_final, "\n")
cat("Proteínas del elastic net:", nrow(proteinas_elastic), "\n")
cat("Proteínas estables (>=60%):", nrow(firma), "\n")
cat("AUC elastic net en evaluación reservada:", auc_elastic, "\n")
cat("AUC firma estable en evaluación reservada:", auc_firma, "\n")

sink()

cat("Resultados guardados en:", salida, "\n")
