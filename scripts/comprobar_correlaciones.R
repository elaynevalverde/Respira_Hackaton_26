library(dplyr)

# 1. Cargar el dataset específico
df <- read.delim("dataset_con_progresion_funcional.tsv", header = TRUE, sep = "\t", stringsAsFactors = FALSE)

# 2. Filtrar solo los pacientes con empeoramiento fisiológico
df_empeoramiento <- df %>% 
  filter(progresion_funcional == "empeoramiento_fisiologico")

cat("Número de pacientes con empeoramiento_fisiologico:", nrow(df_empeoramiento), "\n")

# 3. Extraer únicamente las columnas de proteínas (NPX_)
protein_cols <- grep("^NPX_", colnames(df_empeoramiento), value = TRUE)
protein_matrix <- df_empeoramiento[, protein_cols]

# 4. Calcular la matriz de correlación de Spearman
cor_matrix <- cor(protein_matrix, use = "pairwise.complete.obs", method = "spearman")

# 5. Algoritmo para agrupar proteínas redundantes y decidir cuáles eliminar
threshold_cor <- 0.85
variances <- apply(protein_matrix, 2, var, na.rm = TRUE)
ordered_proteins <- names(sort(variances, decreasing = TRUE)) # Priorizar la de mayor varianza

to_remove <- c()
groups <- list()
group_count <- 1

for (i in 1:(length(ordered_proteins) - 1)) {
  prot_a <- ordered_proteins[i]
  if (prot_a %in% to_remove) next
  
  # Buscar todas las proteínas altamente correlacionadas con prot_a
  similar_proteins <- c()
  for (j in (i + 1):length(ordered_proteins)) {
    prot_b <- ordered_proteins[j]
    if (prot_b %in% to_remove) next
    
    if (!is.na(cor_matrix[prot_a, prot_b]) && abs(cor_matrix[prot_a, prot_b]) > threshold_cor) {
      similar_proteins <- c(similar_proteins, prot_b)
    }
  }
  
  # Si encontramos redundancias, creamos un grupo
  if (length(similar_proteins) > 0) {
    groups[[paste0("Grupo_", group_count)]] <- list(
      conservar = prot_a,
      eliminar = similar_proteins
    )
    to_remove <- c(to_remove, similar_proteins)
    group_count <- group_count + 1
  }
}

# ----------------------------------------------------------------------
# IMPRIMIR QUÉ PROTEÍNAS ELIMINAR DENTRO DE CADA GRUPO
# ----------------------------------------------------------------------
cat("\n====================================================\n")
cat("  GRUPOS DE PROTEÍNAS REDUNDANTES (|r| > 0.85)\n")
cat("====================================================\n\n")

for (g_name in names(groups)) {
  cat(g_name, ":\n")
  cat("  -> CONSERVAR (mayor variabilidad):", groups[[g_name]]$conservar, "\n")
  cat("  -> ELIMINAR  (redundantes):      ", paste(groups[[g_name]]$eliminar, collapse = ", "), "\n\n")
}

cat("====================================================\n")
cat("RESUMEN:\n")
cat("Proteínas iniciales:              ", length(protein_cols), "\n")
cat("Proteínas a ELIMINAR por grupo:   ", length(to_remove), "\n")
cat("Proteínas ÚNICAS a CONSERVAR:     ", length(protein_cols) - length(to_remove), "\n")

# 6. Crear el dataframe final sin las proteínas eliminadas
df_limpio <- df %>% select(-all_of(to_remove))

