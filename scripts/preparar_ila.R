# 1. Cargar datos
datos <- read.delim("reto_fibrosis_pulmonar_dataset_participantes.tsv")

# Identificar la columna de grupos (ajusta "grupo" si se llama de otro modo, p. ej. "group")
col_grupo <- grep("group|grupo", colnames(datos), ignore.case = TRUE, value = TRUE)[1]

# 2. Filtrar subconjunto ILA (650 pacientes)
grupos_ila <- c("Progressive_ILA", "Stable_fibrotic_ILA", "Non_stable_fibrotic_ILA")
datos_ila <- datos[datos[[col_grupo]] %in% grupos_ila, ]

# 3. Definir la variable diana binaria (1 = Progressive, 0 = Controles)
datos_ila$target <- ifelse(datos_ila[[col_grupo]] == "Progressive_ILA", 1, 0)

cat("\n========================================\n")
cat("      RESUMEN COHORTE ILA (N =", nrow(datos_ila), ")\n")
cat("========================================\n")
cat("Casos (Progressive_ILA [1]):", sum(datos_ila$target == 1), "\n")
cat("Controles (Estables/No progresivos [0]):", sum(datos_ila$target == 0), "\n\n")

# 4. Extraer matriz de proteínas de la cohorte ILA
proteinas_ila <- datos_ila[, 16:(ncol(datos_ila)-1)] # excluye metadata y la nueva col 'target'

# 5. Filtrar proteínas con varianza cero o casi cero
varianzas <- apply(proteinas_ila, 2, var, na.rm = TRUE)
prot_sin_varianza <- sum(varianzas == 0, na.rm = TRUE)
cat("Proteínas con varianza 0 a eliminar:", prot_sin_varianza, "\n")

if (prot_sin_varianza > 0) {
  proteinas_ila <- proteinas_ila[, varianzas > 0]
}

# 6. Imputación por mediana de los valores NAs (~1.99%)
cat("Imputando valores NAs restantes mediante mediana por columna...\n")
proteinas_imputadas <- apply(proteinas_ila, 2, function(x) {
  x[is.na(x)] <- median(x, na.rm = TRUE)
  return(x)
})
proteinas_imputadas <- as.data.frame(proteinas_imputadas)

# 7. Guardar el dataset de trabajo limpio y preparado
dataset_preparado <- cbind(datos_ila[, 1:15], target = datos_ila$target, proteinas_imputadas)
write.table(dataset_preparado, "ila_cohort_processed.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

cat("\n========================================\n")
cat("¡PROCESO COMPLETADO!\n")
cat("Archivo guardado: 'ila_cohort_processed.tsv'\n")
cat("Dimensiones finales:", dim(dataset_preparado)[1], "pacientes x", dim(dataset_preparado)[2], "columnas\n")
cat("========================================\n")
