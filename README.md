# Respira Hackathon 2026 — Biomarcadores de progresión en fibrosis pulmonar

## Identificación de una firma proteómica sérica asociada a Progressive_ILA

**Team Name:** yukiyuk  
**Team Members:** David Lázaro, Jan Jardi, ZhiPeng Pei, Elayne Valverde

## Descripción del Proyecto
En este proyecto analizamos un panel de **2.944 proteínas séricas NPX** en una cohorte de **1.000 pacientes** para identificar una firma proteómica que nos permita predecir que pacientes con ILA no progresiva evolucionarán a **progressive_ILA** y/o **EPID**.

```text
Control de calidad
        ↓
Caracterización de la cohorte
        ↓
Cribado proteómico + Elastic Net
        ↓
Estabilidad de la firma
        ↓
Evaluación en cohorte reservada
        ↓
Comparación con variables clínicas
```

## Flujo Completo del Proyecto
```text
                    DATASET
                       │
                       ▼
             ┌───────────────────┐
             │ CONTROL DE CALIDAD│
             └─────────┬─────────┘
                       │
                       ▼
                 2.944 proteínas
                       │
                       ▼
             ┌───────────────────┐
             │ COHORTE ILA       │
             │ n = 650           │
             └─────────┬─────────┘
                       │
             ┌─────────┴─────────┐
             ▼                   ▼
   Análisis secundario      MODELO PRINCIPAL
   empeoramiento funcional  Progressive_ILA
             │                   │
             ▼                   ▼
           LASSO          Cribado ajustado
             │                   │
             ▼                   ▼
        8 proteínas         Elastic Net
                                 │
                                 ▼
                           14 proteínas
                                 │
                                 ▼
                          50 remuestreos
                                 │
                                 ▼
                            5 proteínas
                                 │
                                 ▼
                        PTX3 · POSTN · GDF15
                           SFTPD · WFDC2
                                 │
                                 ▼
                             AUC = 0,793
                                 │
                                 ▼
                          + clínica basal
                                 │
                                 ▼
                             AUC = 0,959
```

## Estructura del Repositorio
```text
Respira_Hackaton_26/
│
├── README.md
│
├── data/
│   └── reto_fibrosis_pulmonar_dataset_participantes.tsv
│
├── scripts/
│   ├── control_de_calidad.R
│   ├── comprobar_delta.R
|   ├── comprobar_correlaciones.R
|   ├── 
|   ├── guia_comandos_exploracion_fibrosis.html
│
├── results/
│   ├── QC_missingness_proteinas.tsv
│   ├── datos_proteomica_QC.tsv
|   ├── 
│
└── conclussion/
    └── Grupo03_HKfibrosis_expo.pptx
```
