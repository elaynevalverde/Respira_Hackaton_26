# Reto 4: Fibrosis Pulmonar - Prediciendo la fibrosis antes de que sea irreversible
**Team Name:** yukiyuk  
**Team Members:** David Lázaro, Jan Jardi, ZhiPeng Pei, Elayne Valverde

## Descripción del Proyecto
El objetivo principal de este proyecto es identificar una **firma molecular sencilla** basada en proteómica que permita detectar a los pacientes con anomalías pulmonares intersticiales (ILA) en riesgo de progresar hacia la fibrosis pulmonar idiopática (FPI).

## Metodología y Flujo de Análisis (en R)
**1. Control de calidad (Proteómica Olink):** Filtrado y eliminación de proteínas con más de un 20% de valores ausentes (NA).  
**2. Ajuste de Variables:** Corrección de la longitud telomérica (ratio T/S) en función de la edad del paciente.  
**3. Selección de la Firma Molecular:** Aplicación del algoritmo de regularización LASSO para la reducción de dimensionalidad y selección de marcadores predictivos.  
**4. Evaluación del Modelo:** Medición del desempeño del clasificador mediante la curva ROC y el cálculo del área bajo la curva (AUC).  

## Estructura del Repositorio
- README.md -> Información general del proyecto, equipo y metodología.
- analisis_fibrosis.R -> Script principal en R con el preprocesamiento de datos, ajuste de modelo LASSO y evaluación.
