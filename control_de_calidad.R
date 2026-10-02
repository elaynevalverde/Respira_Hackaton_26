# ============================================================
# CONTROL DE CALIDAD
# ------------------------------------------------------------
# 1. Cargar datos
# ------------------------------------------------------------

datos <- read.delim(
  "reto_fibrosis_pulmonar_dataset_participantes.tsv",
  header = TRUE,
  sep = "\t",
  stringsAsFactors = FALSE,
  check.names = FALSE
)

cat("============================================\n")
cat("CONTROL DE CALIDAD\n")
cat("============================================\n\n")


# ------------------------------------------------------------
# 2. Comprobación general del dataset
# ------------------------------------------------------------

cat(">>> 1. ESTRUCTURA DEL DATASET\n\n")

cat("Número de pacientes:", nrow(datos), "\n")
cat("Número total de variables:", ncol(datos), "\n")

cat("\nValores duplicados de nombres de columnas:",
    sum(duplicated(names(datos))), "\n")


# ------------------------------------------------------------
# 3. Identificar proteínas
# ------------------------------------------------------------
# Las proteínas se identifican por el prefijo NPX_
# Esto es más robusto que utilizar posiciones fijas
# como 16:ncol(datos).

proteinas_nombres <- grep(
  "^NPX_",
  names(datos),
  value = TRUE
)

proteinas <- datos[, proteinas_nombres, drop = FALSE]

cat("\nNúmero de proteínas:", ncol(proteinas), "\n")


# ------------------------------------------------------------
# 4. Comprobar valores ausentes en variables clínicas
# ------------------------------------------------------------

cat("\n============================================\n")
cat(">>> 2. VALORES AUSENTES - VARIABLES CLINICAS\n")
cat("============================================\n\n")

variables_clinicas <- setdiff(
  names(datos),
  proteinas_nombres
)

na_clinicas <- colSums(is.na(datos[, variables_clinicas, drop = FALSE]))

tabla_na_clinicas <- data.frame(
  Variable = names(na_clinicas),
  N_NA = as.integer(na_clinicas),
  Porcentaje_NA = round(
    100 * na_clinicas / nrow(datos),
    2
  )
)

print(tabla_na_clinicas)


# ------------------------------------------------------------
# 5. QC DE PACIENTES
# ------------------------------------------------------------
# Se calcula cuántas proteínas faltan para cada paciente.
#
# IMPORTANTE:
# El criterio del 20% se utiliza aquí para DESCRIBIR
# la calidad de los pacientes.

cat("\n============================================\n")
cat(">>> 3. VALORES AUSENTES - PACIENTES\n")
cat("============================================\n\n")

na_por_paciente <- rowSums(is.na(proteinas))
porcentaje_na_por_paciente <- (na_por_paciente / ncol(proteinas)) * 100

cat("Mínimo % de NA entre pacientes:", round(min(porcentaje_na_por_paciente), 2), "%\n")
cat("Máximo % de NA entre pacientes:", round(max(porcentaje_na_por_paciente), 2), "%\n")
cat("Media % de NA entre pacientes:", round(mean(porcentaje_na_por_paciente), 2), "%\n")
cat("Mediana % de NA entre pacientes:", round(median(porcentaje_na_por_paciente), 2), "%\n")

# Criterio de exclusión de pacientes
umbral_na_pacientes <- 20
pacientes_invalidos <- which(porcentaje_na_por_paciente >= umbral_na_pacientes)
pacientes_validos   <- which(porcentaje_na_por_paciente < umbral_na_pacientes)

cat("\n--------------------------------------------\n")
cat("Criterio de exclusión de pacientes:\n")
cat(">= ", umbral_na_pacientes, "% de valores ausentes\n", sep = "")
cat("--------------------------------------------\n\n")

cat("Pacientes totales:", nrow(datos), "\n")
cat("Pacientes válidos:", length(pacientes_validos), "\n")
cat("Pacientes excluidos:", length(pacientes_invalidos), "\n")


# ------------------------------------------------------------
# 6. QC DE PROTEINAS
# ------------------------------------------------------------

cat("\n============================================\n")
cat(">>> 4. VALORES AUSENTES - PROTEINAS\n")
cat("============================================\n\n")

# Número de NA por proteína
na_por_proteina <- colSums(is.na(proteinas))

# Porcentaje de NA por proteína
pct_na_proteina <- colMeans(is.na(proteinas)) * 100


# ------------------------------------------------------------
# 7. Resumen de missingness de proteínas
# ------------------------------------------------------------

cat("Mínimo % de NA entre proteínas:",
    round(min(pct_na_proteina), 2), "%\n")

cat("Máximo % de NA entre proteínas:",
    round(max(pct_na_proteina), 2), "%\n")

cat("Media % de NA entre proteínas:",
    round(mean(pct_na_proteina), 2), "%\n")

cat("Mediana % de NA entre proteínas:",
    round(median(pct_na_proteina), 2), "%\n")


# ------------------------------------------------------------
# 8. Aplicar criterio de exclusión de proteínas
# ------------------------------------------------------------
# Se consideran inválidas las proteínas con >=20% de NA.

umbral_na <- 20

proteinas_invalidas <- names(
  pct_na_proteina[pct_na_proteina >= umbral_na]
)

proteinas_validas <- names(
  pct_na_proteina[pct_na_proteina < umbral_na]
)


cat("\n--------------------------------------------\n")
cat("Criterio de exclusión de proteínas:\n")
cat(">= ", umbral_na, "% de valores ausentes\n", sep = "")
cat("--------------------------------------------\n\n")

cat("Proteínas totales:",
    length(proteinas_nombres), "\n")

cat("Proteínas válidas:",
    length(proteinas_validas), "\n")

cat("Proteínas excluidas:",
    length(proteinas_invalidas), "\n")


# ------------------------------------------------------------
# 9. Mostrar proteínas con mayor missingness
# ------------------------------------------------------------

cat("\n============================================\n")
cat(">>> 5. PROTEINAS CON MAYOR MISSINGNESS\n")
cat("============================================\n\n")

top_na <- data.frame(
  Proteina = names(pct_na_proteina),
  N_NA = as.integer(na_por_proteina),
  Porcentaje_NA = round(pct_na_proteina, 2)
)

top_na <- top_na[
  order(-top_na$Porcentaje_NA),
]

print(
  head(top_na, 10),
  row.names = FALSE
)


# ------------------------------------------------------------
# 10. Missingness global de las proteínas
# ------------------------------------------------------------

total_valores_proteinas <- nrow(proteinas) * ncol(proteinas)

total_na_proteinas <- sum(is.na(proteinas))

porcentaje_na_global <- (
  total_na_proteinas /
    total_valores_proteinas
) * 100

cat("\n============================================\n")
cat(">>> 6. MISSINGNESS GLOBAL\n")
cat("============================================\n\n")

cat("Total de mediciones proteómicas:",
    total_valores_proteinas, "\n")

cat("Total de valores ausentes:",
    total_na_proteinas, "\n")

cat("Porcentaje global de valores ausentes:",
    round(porcentaje_na_global, 2), "%\n")


# ------------------------------------------------------------
# 11. Crear dataset proteómico después del QC
# ------------------------------------------------------------
# Aquí solamente se eliminan las proteínas que superan
# el umbral de missingness.
#
# Los pacientes se mantienen.

datos_proteomica_qc <- datos[, c(
  variables_clinicas,
  proteinas_validas
), drop = FALSE]


# ------------------------------------------------------------
# 12. Comprobación final
# ------------------------------------------------------------

cat("\n============================================\n")
cat(">>> 7. RESULTADO FINAL DEL CONTROL DE CALIDAD\n")
cat("============================================\n\n")

cat("Pacientes conservados:",
    nrow(datos_proteomica_qc), "\n")

cat("Proteínas antes del QC:",
    length(proteinas_nombres), "\n")

cat("Proteínas después del QC:",
    length(proteinas_validas), "\n")

cat("Proteínas eliminadas:",
    length(proteinas_invalidas), "\n")

cat("\n")


# ------------------------------------------------------------
# 13. Listado de proteínas eliminadas
# ------------------------------------------------------------

if (length(proteinas_invalidas) > 0) {

  cat("Proteínas eliminadas por >=20% NA:\n\n")

  print(proteinas_invalidas)

} else {

  cat("No se ha eliminado ninguna proteína por el criterio",
      "de >=20% de valores ausentes.\n")
}


# ------------------------------------------------------------
# 14. Guardar resultados
# ------------------------------------------------------------

write.table(
  datos_proteomica_qc,
  "datos_proteomica_QC.tsv",
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

write.table(
  top_na,
  "QC_missingness_proteinas.tsv",
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)


cat("\n============================================\n")
cat("CONTROL DE CALIDAD FINALIZADO\n")
cat("============================================\n\n")

cat("Archivo generado:\n")
cat("- datos_proteomica_QC.tsv\n")
cat("- QC_missingness_proteinas.tsv\n")
