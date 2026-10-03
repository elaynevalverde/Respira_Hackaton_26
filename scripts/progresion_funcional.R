datos <- read.delim(
  "reto_fibrosis_pulmonar_dataset_participantes.tsv",
  check.names = FALSE,
  stringsAsFactors = FALSE,
  na.strings = c("NA", "NaN", "")
)

requeridas <- c(
  "patient_id", "clinic_group",
  "delta_fvc", "dlco_basal", "dlco_v2"
)
stopifnot(all(requeridas %in% names(datos)))

# Cambio en DLCO entre la visita basal y la visita 2.
datos$delta_dlco <- datos$dlco_v2 - datos$dlco_basal

# Criterios funcionales de empeoramiento.
datos$empeora_fvc <- datos$delta_fvc <= -5
datos$empeora_dlco <- datos$delta_dlco <= -10

datos$progresion_funcional <- ifelse(
  is.na(datos$empeora_fvc) | is.na(datos$empeora_dlco),
  NA_character_,
  ifelse(
    datos$empeora_fvc | datos$empeora_dlco,
    "empeoramiento_fisiologico",
    "sin_empeoramiento_fisiologico"
  )
)

# Indica qué criterio se cumple en cada paciente.
datos$tipo_empeoramiento_funcional <- ifelse(
  is.na(datos$empeora_fvc) | is.na(datos$empeora_dlco),
  NA_character_,
  ifelse(
    datos$empeora_fvc & datos$empeora_dlco,
    "FVC_y_DLCO",
    ifelse(
      datos$empeora_fvc,
      "solo_FVC",
      ifelse(datos$empeora_dlco, "solo_DLCO", "ninguno")
    )
  )
)

write.table(
  datos,
  "dataset_con_progresion_funcional.tsv",
  sep = "\t",
  row.names = FALSE,
  quote = FALSE,
  na = "NA"
)

cat("Criterios:\n")
cat("- FVC: delta_fvc <= -5 puntos porcentuales\n")
cat("- DLCO: delta_dlco <= -10 puntos porcentuales\n\n")

cat("Resumen del tipo de empeoramiento:\n")
print(table(datos$tipo_empeoramiento_funcional, useNA = "ifany"))

cat("\nPor grupo clínico:\n")
print(table(
  datos$clinic_group,
  datos$tipo_empeoramiento_funcional,
  useNA = "ifany"
))

cat("\nResumen de delta_DLCO:\n")
print(summary(datos$delta_dlco))

cat("\nArchivo creado:",
    normalizePath("dataset_con_progresion_funcional.tsv"),
    "\n")
