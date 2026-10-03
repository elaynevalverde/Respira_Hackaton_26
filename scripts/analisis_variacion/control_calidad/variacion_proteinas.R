datos <- read.delim(
  "reto_fibrosis_pulmonar_dataset_participantes.tsv",
  check.names = FALSE,
  stringsAsFactors = FALSE,
  na.strings = c("NA", "NaN", "")
)

stopifnot(
  all(c("patient_id", "clinic_group") %in% names(datos)),
  !anyDuplicated(names(datos)),
  !anyNA(datos$patient_id),
  !anyDuplicated(datos$patient_id),
  !anyNA(datos$clinic_group)
)

proteinas <- grep("^NPX_", names(datos), value = TRUE)

stopifnot(
  nrow(datos) == 1000,
  length(proteinas) == 2944,
  all(vapply(datos[proteinas], is.numeric, logical(1)))
)

grupos <- c(
  "Non_stable_fibrotic_ILA",
  "Stable_fibrotic_ILA",
  "Progressive_ILA"
)

ila <- datos[datos$clinic_group %in% grupos, , drop = FALSE]
ila <- ila[order(ila$patient_id), , drop = FALSE]

stopifnot(all(as.integer(table(
  factor(ila$clinic_group, levels = grupos)
)) == c(200, 150, 300)))

ila$outcome <- as.integer(ila$clinic_group == "Progressive_ILA")

set.seed(20261001)

indices <- unlist(lapply(grupos, function(g) {
  filas <- which(ila$clinic_group == g)
  sample(filas, size = floor(0.8 * length(filas)))
}), use.names = FALSE)

ila$conjunto <- "evaluacion"
ila$conjunto[indices] <- "desarrollo"

desarrollo <- ila[ila$conjunto == "desarrollo", , drop = FALSE]
evaluacion <- ila[ila$conjunto == "evaluacion", , drop = FALSE]

stopifnot(nrow(desarrollo) == 520, nrow(evaluacion) == 130)

id <- Sys.getenv(
  "SLURM_JOB_ID",
  unset = format(Sys.time(), "%Y%m%d_%H%M%S")
)
salida <- file.path("control_calidad", paste0("variacion_", id))

if (dir.exists(salida)) stop("La carpeta de salida ya existe.")
dir.create(salida)

saveRDS(desarrollo, file.path(salida, "desarrollo.rds"))
saveRDS(evaluacion, file.path(salida, "evaluacion_reservada.rds"))

write.table(
  ila[, c("patient_id", "clinic_group", "outcome", "conjunto")],
  file.path(salida, "asignacion_pacientes.tsv"),
  sep = "\t", row.names = FALSE, quote = FALSE
)

informe <- do.call(rbind, lapply(proteinas, function(p) {
  x <- desarrollo[[p]]
  disponibles <- x[!is.na(x)]

  if (any(!is.finite(disponibles))) {
    stop(paste("Valor infinito en:", p))
  }

  n <- length(disponibles)
  distintos <- length(unique(disponibles))

  estado <- if (n == 0) {
    "sin_datos"
  } else if (n == 1) {
    "una_medicion"
  } else if (distintos == 1) {
    "constante"
  } else {
    "variable"
  }

  data.frame(
    proteina = p,
    disponibles = n,
    ausentes = sum(is.na(x)),
    valores_distintos = distintos,
    minimo = if (n > 0) min(disponibles) else NA_real_,
    maximo = if (n > 0) max(disponibles) else NA_real_,
    desviacion_estandar = if (n > 1) sd(disponibles) else NA_real_,
    estado = estado
  )
}))

informe <- informe[
  order(informe$desviacion_estandar, informe$proteina, na.last = TRUE),
]

write.table(
  informe,
  file.path(salida, "variacion_proteinas.tsv"),
  sep = "\t", row.names = FALSE, quote = FALSE, na = "NA"
)

capture.output(
  sessionInfo(),
  file = file.path(salida, "entorno_R.txt")
)

cat("Pacientes de desarrollo:", nrow(desarrollo), "\n")
cat("Pacientes reservados:", nrow(evaluacion), "\n")
cat("Proteínas revisadas:", nrow(informe), "\n\n")

cat("Resumen de estados:\n")
print(table(factor(
  informe$estado,
  levels = c("sin_datos", "una_medicion", "constante", "variable")
)))

cat("\n20 proteínas con menor desviación estándar:\n")
print(head(informe, 20), row.names = FALSE)

cat("\nResultados:", normalizePath(salida), "\n")
cat("No se ha eliminado ninguna proteína.\n")
