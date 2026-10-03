datos <- read.delim("reto_fibrosis_pulmonar_dataset_participantes.tsv")

fvc_ultima <- ifelse(!is.na(datos/(fvc_v3), datos/)fvc_v3, datos$fvc_v2)
delta_calculado <- fvc_ultima - datos$fvc_basal
diferencia <- abs(delta_calculado - datos$delta_fvc)

num_discrepancias <- sum(diferencia > 0.01, na.rm = TRUE)

cat("\n========================================\n")
cat("RESULTADO DE LA COMPROBACIÓN:\n")
cat("Pacientes con discrepancia en delta_fvc:", num_discrepancias, "\n")
cat("========================================\n\n")

if (num_discrepancias > 0) {
  cat("Muestra de casos donde no coincide:\n")
  indices <- which(diferencia > 0.01)
  muestra <- datos[indices, c("patient_id", "fvc_basal", "fvc_v2", "fvc_v3", "delta_fvc")]
  muestra$delta_calculado <- delta_calculado[indices]
  print(head(muestra))
} else {
  cat("¡Coincidencia confirmada. Todos los deltas concuerdan exactamente.\n")
}
