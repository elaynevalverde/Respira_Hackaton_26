datos <- read.delim("reto_fibrosis_pulmonar_dataset_participantes.tsv")

# Columnas de proteínas (de la 16 a la última)
proteinas <- datos[, 16:ncol(datos)]

# 1. Control de calidad: Pacientes
pct_na_pacientes <- rowMeans(is.na(proteinas)) * 100
pacientes_validos    <- datos[pct_na_pacientes < 20, ]
pacientes_excluidos  <- datos[pct_na_pacientes >= 20, ]

cat("\n========================================\n")
cat("      CONTROL DE CALIDAD: PACIENTES     \n")
cat("========================================\n")
cat("Total de pacientes evaluados:        ", nrow(datos), "\n")
cat("Pacientes válidos (< 20% NAs):       ", nrow(pacientes_validos), " (", round(nrow(pacientes_validos)/nrow(datos)*100, 2), "%)\n", sep="")
cat("Pacientes a descartar (>= 20% NAs):  ", nrow(pacientes_excluidos), "\n")
cat("Máximo de NAs en un solo paciente:   ", round(max(pct_na_pacientes), 2), "%\n")
cat("Media de NAs por paciente:           ", round(mean(pct_na_pacientes), 2), "%\n\n")

# 2. Control de calidad: Proteínas
pct_na_proteinas <- colMeans(is.na(proteinas)) * 100
proteinas_invalidas <- sum(pct_na_proteinas >= 20)

# Cálculo del Top 5 de proteínas con más NAs
nas_abs <- colSums(is.na(proteinas))
top5_nas <- head(sort(nas_abs, decreasing = TRUE), 5)
top5_pct <- round((top5_nas / nrow(datos)) * 100, 2)

cat("========================================\n")
cat("      CONTROL DE CALIDAD: PROTEÍNAS    \n")
cat("========================================\n")
cat("Proteínas con >= 20% NAs a eliminar: ", proteinas_invalidas, "\n\n")
cat("TOP 5 PROTEÍNAS CON MÁS NAs:\n")
for (i in 1:length(top5_nas)) {
  cat(sprintf(" %d. %s: %d NAs (%.2f%%)\n", i, names(top5_nas)[i], top5_nas[i], top5_pct[i]))
}
cat("========================================\n\n")

Llegamos a la conclusión de que ninguna proteína será eliminada según el límite del 20% de NAs.
Asímismo, ningún paciente será descartado según este criterio.
