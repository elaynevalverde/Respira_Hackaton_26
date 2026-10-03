# ---- 0. Rutas y parámetros -------------------------------------------------
ruta_rds   <- "analisis_variacion/control_calidad/variacion_46942988/desarrollo.rds"
dir_salida <- "analisis_variacion/control_calidad/variacion_46942988"
umbral     <- 0.90

# ---- 1. Leer datos y comprobar que son los esperados -----------------------
dat <- readRDS(ruta_rds)
dat <- as.data.frame(dat)

cat("Filas:", nrow(dat), " Columnas:", ncol(dat), "\n")
if ("clinic_group" %in% names(dat)) print(table(dat$clinic_group))

# ---- 2. Identificar columnas de proteínas ----------------------------------
cols_npx <- grep("^NPX_", names(dat), value = TRUE)
cat("Proteínas (NPX_):", length(cols_npx), "\n")

X <- as.matrix(dat[, cols_npx])
storage.mode(X) <- "double"

# ---- 3. Correlación de Spearman con pares completos ------------------------
R <- cor(X, method = "spearman", use = "pairwise.complete.obs")

presente <- 1 * !is.na(X)
N <- crossprod(presente)

# ---- 4. Quedarse solo con parejas distintas (triángulo superior) -----------
idx_sup   <- which(upper.tri(R))
rho_sup   <- R[idx_sup]
n_pares_total <- length(idx_sup)
n_pares_validos <- sum(!is.na(rho_sup))

fuertes <- idx_sup[which(abs(rho_sup) >= umbral)]
pos     <- arrayInd(fuertes, dim(R))

tabla <- data.frame(
  proteina_1  = cols_npx[pos[, 1]],
  proteina_2  = cols_npx[pos[, 2]],
  rho         = R[fuertes],
  abs_rho     = abs(R[fuertes]),
  n_pacientes = N[fuertes],
  stringsAsFactors = FALSE
)
tabla <- tabla[order(-tabla$abs_rho), ]

# ---- 5. Guardar la tabla TSV -----------------------------------------------
write.table(tabla, file.path(dir_salida, "parejas_spearman_ge_0.90.tsv"),
            sep = "\t", quote = FALSE, row.names = FALSE)

# ---- 6. Resumen ------------------------------------------------------------
n_prot_implicadas <- length(unique(c(tabla$proteina_1, tabla$proteina_2)))

top   <- head(order(abs(rho_sup), decreasing = TRUE, na.last = NA), 20)
pos20 <- arrayInd(idx_sup[top], dim(R))
top20 <- data.frame(
  proteina_1  = cols_npx[pos20[, 1]],
  proteina_2  = cols_npx[pos20[, 2]],
  rho         = R[idx_sup[top]],
  abs_rho     = abs(R[idx_sup[top]]),
  n_pacientes = N[idx_sup[top]]
)

sink(file.path(dir_salida, "resumen_correlaciones.txt"))
cat("Parejas evaluadas (posibles):      ", n_pares_total, "\n")
cat("Parejas con rho calculable:        ", n_pares_validos, "\n")
cat("Parejas con |rho| >=", umbral, ":     ", nrow(tabla), "\n")
cat("Proteínas en >=1 pareja fuerte:    ", n_prot_implicadas, "\n\n")
cat("Top 20 parejas por |rho|:\n")
print(top20, row.names = FALSE)
sink()

print(top20, row.names = FALSE)
