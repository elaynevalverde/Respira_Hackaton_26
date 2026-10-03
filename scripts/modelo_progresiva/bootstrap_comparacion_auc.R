ruta <- "modelo_progresiva/comparacion_46951116/predicciones_evaluacion.tsv"
salida <- "modelo_progresiva/comparacion_46951116/bootstrap_auc.txt"

datos <- read.table(ruta, header = TRUE, sep = "\t", check.names = FALSE)

auc_rangos <- function(y, prob) {
  n1 <- sum(y == 1)
  n0 <- sum(y == 0)
  rangos <- rank(prob, ties.method = "average")
  (sum(rangos[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

set.seed(20261002)
B <- 5000

auc_clinica <- numeric(B)
auc_combinada <- numeric(B)

for (b in seq_len(B)) {
  repetir <- sample(seq_len(nrow(datos)), nrow(datos), replace = TRUE)
  muestra <- datos[repetir, ]

  if (length(unique(muestra$outcome_real)) == 2) {
    auc_clinica[b] <- auc_rangos(
      muestra$outcome_real,
      muestra$probabilidad_clinica
    )

    auc_combinada[b] <- auc_rangos(
      muestra$outcome_real,
      muestra$probabilidad_clinica_mas_firma
    )
  } else {
    auc_clinica[b] <- NA
    auc_combinada[b] <- NA
  }
}

diferencia <- auc_combinada - auc_clinica

sink(salida)
cat("AUC clínica:", auc_rangos(datos$outcome_real, datos$probabilidad_clinica), "\n")
cat("AUC clínica + firma:", auc_rangos(datos$outcome_real, datos$probabilidad_clinica_mas_firma), "\n")
cat("Diferencia observada:", auc_rangos(datos$outcome_real, datos$probabilidad_clinica_mas_firma) -
    auc_rangos(datos$outcome_real, datos$probabilidad_clinica), "\n\n")

cat("IC 95% bootstrap de la diferencia de AUC:\n")
print(quantile(diferencia, c(0.025, 0.975), na.rm = TRUE))

cat("\nProporción de remuestreos con mejora positiva:\n")
print(mean(diferencia > 0, na.rm = TRUE))
sink()
