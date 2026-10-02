# ============================================================
# RESPIRA HACKATHON 2026
# Reto 4 - Fibrosis pulmonar
# ============================================================


## 1. CONFIGURACIÓN --------------------------------------------

# Librerías
# Rutas
# Semilla aleatoria


## 2. CARGA DE DATOS --------------------------------------------
# Leer datos desde MareNostrum
Desde Bash Terminal:
	ssh nct01208@glogin1.bsc.es
Luego pide la contraseña.

Ubicarnos dentro de nuestro usuario donde descargar los datos:
	cd /gpfs/scratch/nct_391/nct01208/fibrosis
	cd 'DATOS FIBROSIS PULMONAR'/
	ls --> Aparecen los datos del reto en un zip.
Primero hacer unzip del archivo con los datos de nuestro reto FIBROSIS.
	cd 'Datos trabajo'/
	ls --> muestra los cuatro archivos, datos de los pacientes y los diccionarios.


## 3. EXPLORACIÓN ----------------------------------------------

# Número de pacientes
# Variables disponibles
# Distribución del outcome
# Datos faltantes
# Variables clínicas
# Proteínas


## 4. CONTROL DE CALIDAD ---------------------------------------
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

## 5. PREPROCESAMIENTO -----------------------------------------

# Transformaciones
# Normalización / escalado
# Imputación si procede
# Ajuste por edad/sexo/etc.


# 6. SELECCIÓN DE VARIABLES -----------------------------------

# LASSO
# Selección de proteínas


# 7. MODELO ----------------------------------------------------

# Modelo predictivo


# 8. VALIDACIÓN ------------------------------------------------

# Train/test o cross-validation
# ROC
# AUC
# Sensibilidad / especificidad


# 9. INTERPRETACIÓN --------------------------------------------

# ¿Qué proteínas aparecen?
# ¿Cuántas?
# ¿La firma es sencilla?
# ¿Es clínicamente interpretable?


# 10. FIGURAS --------------------------------------------------

# ROC
# Importancia de variables
# Etc.
