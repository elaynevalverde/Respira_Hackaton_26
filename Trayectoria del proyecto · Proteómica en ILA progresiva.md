## Hackathon · Fibrosis pulmonar

# Trayectoria del proyecto: de 2.944 proteínas a una firma de 5

Cómo pasamos de una cohorte de 1.000 pacientes a una firma proteómica sérica candidata para identificar ILA progresiva, y cómo la complementamos con el análisis de la función pulmonar.

**1.000**pacientes

**2.944**proteínas NPX

**650**pacientes con ILA

**5**proteínas en la firma

**0,959**AUC clínica + firma

Datos y calidad

### Cohorte y control de calidad

150 Healthy_control · 200 Non_stable_fibrotic_ILA · 150 Stable_fibrotic_ILA · 300 Progressive_ILA · 200 Established_ILD.

- Diccionario y dataset coinciden; ninguna proteína constante.
- Sin ausentes en variables clínicas. Ausencia proteica global 1,99 % (máx. 3,7 % por proteína): proteínas bajo el límite de detección, no ceros.
- Seguimiento: visita 2 en los 1.000 (media 1,15 años); visita 3 en 834 (media 2,29 años).

Preprocesado

### Redundancia: no hay proteínas que eliminar

De 4.332.096 parejas, ninguna alcanzó |ρ| ≥ 0,90; la máxima fue 0,244. Se mantuvieron las 2.944 proteínas y la reducción se delegó en el modelo penalizado.

Modelo principal

### Objetivo: identificar Progressive_ILA

**y = 1** Progressive_ILA (300) · **y = 0** Non_stable + Stable ILA (350). Solo proteínas basales; sin variables de seguimiento ni clinic_group.

Desarrollo 520 (240 / 280) · Evaluación reservada 130 (60 / 70).

Modelado

### Elastic net

AUC en validación cruzada según alpha:

α = 1,00 (LASSO)

**0,807**

α = 0,75

**0,809**

α = 0,50

**0,817**

α = 0,25 ✓

**0,822**

Con α = 0,25 se retuvieron **14 proteínas**; AUC en evaluación reservada **0,866**.

Estabilidad

### 50 remuestreos → firma candidata

Cinco proteínas seleccionadas en 50/50 remuestreos (100 %):

PTX3POSTNGDF15SFTPDWFDC2

La firma simple de 5 proteínas alcanza AUC **0,793** en los 130 reservados: la firma realista, cinco y no catorce.

Valor añadido

### ¿Aporta algo sobre la clínica basal?

Firma 5 proteínas

**0,793**

Clínica basal

**0,940**

Clínica + firma

**0,959**

ΔAUC = **0,019** (IC 95 % bootstrap 0,002–0,039); mejora positiva en el 98,4 % de los remuestreos.

Análisis complementario

### Empeoramiento funcional (FVC y DLCO)

**Definición:** ΔFVC ≤ −5 *o* ΔDLCO ≤ −10. ΔFVC usa la última FVC disponible (visita 3, o visita 2 en 166 pacientes); ΔDLCO = DLCO v2 − basal. ΔFVC se verificó contra las mediciones originales en los 1.000 pacientes.

En los 650 con ILA: **435** con empeoramiento y **215** sin él.

| Grupo ILA | Con empeoramiento |
| --- | --- |
| Non_stable_fibrotic_ILA | 78/200 (39,0 %) |
| Stable_fibrotic_ILA | 79/150 (52,7 %) |
| Progressive_ILA | 278/300 (92,7 %) |

Con la etiqueta funcional, LASSO sobre 2.944 proteínas seleccionó 8 (LINC375P, FGA299A, KIAA1551, PTX3, GDF15, WFDC2, SFTPB, VCAM1) con AUC de 0,607 reservada (CV 0,657). La clínica basal logra 0,755 y al añadir proteínas no se retiene ninguna: **para el empeoramiento funcional la proteómica no añadió valor**.

Biología

### Plausibilidad en la literatura

| Proteína | Apoyo | Alcance |
| --- | --- | --- |
| GDF15 | Seleccionada en modelo validado de ILA | Directo en ILA |
| WFDC2 | Asociada a progresión de ILA en dos cohortes | Directo en ILA |
| SFTPD | Meta-análisis de 41 estudios: asociada a progresión | ILD (heterogéneo) |
| PTX3 | Gravedad y resultados adversos en PF-ILD | Indirecto |
| POSTN | Deterioro funcional y mortalidad en FPI | Indirecto |

SFTPB tiene apoyo en ILA; VCAM1 en SSc-ILD (indirecto). No se encontró apoyo directo para LINC375P, FGA299A ni KIAA1551.

### Conclusión y limitación

Identificamos una firma proteómica sérica basal de cinco proteínas (PTX3, POSTN, GDF15, SFTPD y WFDC2) para distinguir ILA progresiva de no progresiva. Fue estable en 50 remuestreos, alcanzó AUC 0,793 en 130 pacientes reservados y elevó la AUC clínica de 0,940 a 0,959.

**Es una validación interna** con una cohorte reservada del mismo dataset. La literatura da coherencia biológica, pero no valida la firma completa: se necesita una cohorte externa antes de cualquier uso clínico.

Elaborado a partir de DATOS.pdf y Notebook.pdf.