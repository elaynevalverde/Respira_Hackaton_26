# Guía de comandos para leer y entender el dataset de fibrosis

Recopilación de los comandos utilizados durante la exploración de la dataset. Los comandos se ejecutan en la terminal de MareNostrum. 

## 1. Entrar y localizar los archivos

Desde la terminal del ordenador, conectarse al clúster:

```bash
ssh nct01208@glogin1.bsc.es
```

Una vez conectado, consultar la ruta actual y listar archivos:

```bash
pwd
ls -lh
```

Entrar en la carpeta compartida del reto:

```bash
cd /gpfs/scratch/nct_391/respira-hackathon/data/
ls -lh
```

Otros comandos de lectura que usamos o propusimos al localizar los datos:

```bash
ls
find . -maxdepth 2 -type f | head -n 60
```

`find` busca archivos en la carpeta actual y sus subcarpetas hasta la profundidad indicada. `head` limita el número de líneas mostradas.

## 2. Inspeccionar y extraer el ZIP de fibrosis

Ver el contenido sin extraerlo:

```bash
unzip -l FIBROSIS-Challenge.zip | head -n 50
```

Crear una carpeta propia y extraer allí el archivo:

```bash
mkdir -p /gpfs/scratch/nct_391/nct01208/fibrosis
unzip -n "/gpfs/scratch/nct_391/respira-hackathon/data/FIBROSIS-Challenge.zip" -d /gpfs/scratch/nct_391/nct01208/fibrosis
cd /gpfs/scratch/nct_391/nct01208/fibrosis
```

`mkdir -p` crea la carpeta si hace falta. `unzip -n` evita sobrescribir archivos existentes. Las comillas permiten usar rutas con espacios. El ZIP original se conserva.

Inspeccionar el ZIP interior:

```bash
unzip -l "DATOS FIBROSIS PULMONAR/Datos trabajo.zip" | head -n 80
```

**Para los siguientes apartados, situarse en la carpeta que contiene los TSV:**

```bash
cd "/gpfs/scratch/nct_391/nct01208/fibrosis/DATOS FIBROSIS PULMONAR/Datos trabajo"
ls
```

Contiene el dataset y el diccionario en formatos TSV y XLSX.

## 3. Leer el diccionario y la cabecera

Primeras entradas del diccionario:

```bash
head -n 25 reto_fibrosis_pulmonar_diccionario_variables.tsv
```

Nombres de las primeras 60 columnas del dataset, uno por línea:

```bash
head -n 1 reto_fibrosis_pulmonar_dataset_participantes.tsv | tr '\t' '\n' | head -n 60
```

Alternativa para mostrar todos los nombres numerados:

```bash
head -n 1 reto_fibrosis_pulmonar_dataset_participantes.tsv | tr '\t' '\n' | nl -ba
```

`tr` cambia los tabuladores por saltos de línea. `nl -ba` numera las líneas.

Ver las 15 entradas no proteicas alineadas en un visor:

```bash
head -n 16 reto_fibrosis_pulmonar_diccionario_variables.tsv | column -t -s $'\t' | less -S
```

Las 16 líneas incluyen la cabecera.

## 4. Contar pacientes, proteínas y grupos

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="clinic_group") grupo=i
    if($i ~ /^NPX_/) proteinas++
  }
  next
}
{
  pacientes++
  conteo[$grupo]++
}
END {
  print "Pacientes:", pacientes
  print "Proteínas:", proteinas
  print "\nPacientes por grupo:"
  for(g in conteo) print g, conteo[g]
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

`awk -F '\t'` interpreta el archivo como una tabla separada por tabuladores. `NR==1` procesa la cabecera; `NF` es el número de campos; `++` incrementa un contador. `END` muestra el resumen al terminar.

**Resultado obtenido:** 1.000 pacientes y 2.944 proteínas. Grupos: `Progressive_ILA` 300; `Healthy_control` 150; `Non_stable_fibrotic_ILA` 200; `Established_ILD` 200; `Stable_fibrotic_ILA` 150.

## 5. Ausentes en las 15 columnas no proteicas

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=15;i++) nombre[i]=$i
  next
}
{
  pacientes++
  for(i=1;i<=15;i++) {
    valor=$i
    gsub(/\r$/, "", valor)
    if(valor=="NA" || valor=="") ausentes[i]++
  }
}
END {
  printf "%-22s %10s %12s\n", "Variable", "Ausentes", "Porcentaje"
  for(i=1;i<=15;i++) {
    printf "%-22s %10d %11.1f%%\n",
      nombre[i], ausentes[i], 100*ausentes[i]/pacientes
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

Cuenta `NA` y celdas vacías. `||` significa «o». `gsub` elimina un posible retorno de carro al final del campo. `printf` presenta números y columnas con formato.

**Resultado:** 166 ausentes (16,6 %) en `time_visit3` y 166 en `fvc_v3`; cero en las otras 13 columnas. No detecta otros códigos de ausencia distintos de los especificados.

## 6. Comprobar si faltan los dos datos de visita 3 en las mismas personas

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="time_visit3") t=i
    if($i=="fvc_v3") f=i
  }
  next
}
{
  falta_t=($t=="NA" || $t=="")
  falta_f=($f=="NA" || $f=="")
  if(falta_t && falta_f) ambas++
  else if(falta_t) solo_t++
  else if(falta_f) solo_f++
  else completas++
}
END {
  print "Ambas disponibles:", completas+0
  print "Ambas ausentes:", ambas+0
  print "Solo falta time_visit3:", solo_t+0
  print "Solo falta fvc_v3:", solo_f+0
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

`&&` significa «y». Cada fila se asigna a una de cuatro situaciones. `+0` muestra cero aunque el contador no se haya incrementado.

**Resultado:** 834 con ambos datos; 166 sin ninguno; cero con solo uno. Confirma coincidencia de ausentes, no su causa.

## 7. Ausentes por proteína: las 20 con más ausencias

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i ~ /^NPX_/) {
      nombre[i]=$i
      sub(/\r$/, "", nombre[i])
    }
  }
  next
}
{
  pacientes++
  for(i in nombre) {
    valor=$i
    sub(/\r$/, "", valor)
    if(valor=="NA" || valor=="") ausentes[i]++
  }
}
END {
  for(i in nombre) {
    printf "%s\t%d\t%.2f\n",
      nombre[i], ausentes[i], 100*ausentes[i]/pacientes
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv |
sort -t $'\t' -k2,2nr |
head -n 20
```

Selecciona columnas que empiezan por `NPX_`, cuenta ausentes y ordena numéricamente por la segunda columna de mayor a menor. La salida contiene nombre, número de ausentes y porcentaje.

**Resultado destacado:** `NPX_BMP26A` tiene el máximo: 37 ausentes (3,70 %). Ninguna proteína supera el 20 % de ausentes detectados.

## 8. Ausentes por paciente: resumen global

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i ~ /^NPX_/) {
      proteinas[i]=1
      total_proteinas++
    }
  }
  next
}
{
  faltan=0
  for(i in proteinas) {
    valor=$i
    sub(/\r$/, "", valor)
    if(valor=="NA" || valor=="") faltan++
  }
  pacientes++
  suma+=faltan
  if(pacientes==1 || faltan<minimo) minimo=faltan
  if(pacientes==1 || faltan>maximo) maximo=faltan
  if(faltan==0) completos++
}
END {
  print "Pacientes:", pacientes
  print "Proteínas por paciente:", total_proteinas
  print "Pacientes sin ausentes en proteínas:", completos+0
  print "Mínimo de ausentes en un paciente:", minimo
  print "Máximo de ausentes en un paciente:", maximo
  printf "Media de ausentes por paciente: %.1f\n", suma/pacientes
  printf "Porcentaje global de mediciones ausentes: %.2f%%\n",
    100*suma/(pacientes*total_proteinas)
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

Reinicia `faltan` en cada paciente. El porcentaje global usa como denominador 1.000 × 2.944 celdas.

**Resultado:** cero pacientes completos; mínimo 33, máximo 83 y media 58,6 ausentes por paciente; 1,99 % global. No significa que el 1,99 % de pacientes tenga ausencias: todos tienen alguna.

## 9. Edad: mínimo, máximo y media

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="age") columna=i
  }
  next
}
{
  edad=$columna
  if(edad=="NA" || edad=="") next
  n++
  suma+=edad
  if(n==1 || edad<minimo) minimo=edad
  if(n==1 || edad>maximo) maximo=edad
}
END {
  print "Pacientes con edad disponible:", n
  print "Edad mínima:", minimo
  print "Edad máxima:", maximo
  if(n>0) printf "Edad media: %.1f años\n", suma/n
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** 1.000 datos, mínimo 45, máximo 85 y media 62,7 años.

## 10. Edad: cuartiles y rango intercuartílico

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="age") columna=i
  }
  next
}
$columna!="NA" && $columna!="" {
  print $columna
}' reto_fibrosis_pulmonar_dataset_participantes.tsv |
sort -n |
awk '
{
  edades[NR]=$1
}
function cuantil(p, posicion, inferior, fraccion) {
  posicion=1+(NR-1)*p
  inferior=int(posicion)
  fraccion=posicion-inferior
  if(fraccion==0) return edades[inferior]
  return edades[inferior]+fraccion*(edades[inferior+1]-edades[inferior])
}
END {
  if(NR==0) {
    print "No hay edades disponibles"
    exit
  }
  q1=cuantil(0.25)
  mediana=cuantil(0.50)
  q3=cuantil(0.75)
  printf "Primer cuartil (Q1): %.2f años\n", q1
  printf "Mediana (Q2): %.2f años\n", mediana
  printf "Tercer cuartil (Q3): %.2f años\n", q3
  printf "Rango intercuartílico: %.2f años\n", q3-q1
}'
```

Primero extrae edades, luego las ordena, y finalmente calcula cuantiles mediante interpolación lineal en la posición `1+(n-1)*p`. Aquí el último `awk` recibe los datos por la tubería, por lo que no necesita un nombre de archivo al final.

**Resultado:** Q1 57, mediana 63, Q3 68 y rango intercuartílico 11 años.

## 11. Recuento por sexo

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="sex") columna=i
  }
  next
}
{
  valor=$columna
  sub(/\r$/, "", valor)
  if(valor=="" || valor=="NA") valor="Ausente"
  conteo[valor]++
  total++
}
END {
  printf "%-12s %10s %12s\n", "Categoría", "Pacientes", "Porcentaje"
  for(valor in conteo) {
    printf "%-12s %10d %11.1f%%\n",
      valor, conteo[valor], 100*conteo[valor]/total
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** H 549 (54,9 %); M 451 (45,1 %), según la codificación del diccionario.

## 12. Exposición al tabaco

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="cigarette_packs_year") columna=i
  }
  next
}
{
  valor=$columna
  if(valor=="NA" || valor=="") next
  valor=valor+0
  n++
  suma+=valor
  if(valor==0) ceros++
  if(n==1 || valor<minimo) minimo=valor
  if(n==1 || valor>maximo) maximo=valor
}
END {
  print "Pacientes con dato disponible:", n
  print "Pacientes con valor cero:", ceros+0
  if(n>0) {
    printf "Porcentaje con valor cero: %.1f%%\n", 100*ceros/n
    print "Mínimo:", minimo
    print "Máximo:", maximo
    printf "Media: %.2f paquetes-año\n", suma/n
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** 1.000 disponibles; 81 ceros (8,1 %); mínimo 0, máximo 46,9 y media 17,06 paquetes-año. Los ceros se incluyen en la media. La columna no distingue por sí sola fumadores actuales de exfumadores.

## 13. Índice de masa corporal

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="bmi") columna=i
  }
  next
}
{
  valor=$columna
  if(valor=="NA" || valor=="") next
  valor=valor+0
  n++
  suma+=valor
  if(n==1 || valor<minimo) minimo=valor
  if(n==1 || valor>maximo) maximo=valor
}
END {
  print "Pacientes con IMC disponible:", n
  if(n>0) {
    printf "IMC mínimo: %.2f kg/m²\n", minimo
    printf "IMC máximo: %.2f kg/m²\n", maximo
    printf "IMC medio: %.2f kg/m²\n", suma/n
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** 1.000 disponibles; mínimo 18,00; máximo 41,70; media 25,99 kg/m².

## 14. Patrón radiológico

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="ct_pattern") columna=i
  }
  next
}
{
  valor=$columna
  sub(/\r$/, "", valor)
  if(valor=="" || valor=="NA") valor="Ausente"
  conteo[valor]++
  total++
}
END {
  printf "%-22s %10s %12s\n", "Patrón", "Pacientes", "Porcentaje"
  for(valor in conteo) {
    printf "%-22s %10d %11.1f%%\n",
      valor, conteo[valor], 100*conteo[valor]/total
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** `Fibrotic_ILA` 277; `Definite_UIP` 149; `No_ILA` 156; `Non_fibrotic_ILA` 210; `Probable_UIP` 208. Sus porcentajes son 27,7; 14,9; 15,6; 21,0 y 20,8 %, respectivamente. Patrón radiológico y grupo clínico son columnas distintas.

## 15. FVC basal

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="fvc_basal") columna=i
  }
  next
}
{
  valor=$columna
  if(valor=="NA" || valor=="") next
  valor=valor+0
  n++
  suma+=valor
  if(n==1 || valor<minimo) minimo=valor
  if(n==1 || valor>maximo) maximo=valor
}
END {
  print "Pacientes con FVC basal disponible:", n
  if(n>0) {
    printf "FVC basal mínima: %.2f %% del predicho\n", minimo
    printf "FVC basal máxima: %.2f %% del predicho\n", maximo
    printf "FVC basal media: %.2f %% del predicho\n", suma/n
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** 1.000 disponibles; mínimo 45,70; máximo 119,90; media 82,53 % del predicho.

## 16. DLCO basal

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="dlco_basal") columna=i
  }
  next
}
{
  valor=$columna
  if(valor=="NA" || valor=="") next
  valor=valor+0
  n++
  suma+=valor
  if(n==1 || valor<minimo) minimo=valor
  if(n==1 || valor>maximo) maximo=valor
}
END {
  print "Pacientes con DLCO basal disponible:", n
  if(n>0) {
    printf "DLCO basal mínima: %.2f %% del predicho\n", minimo
    printf "DLCO basal máxima: %.2f %% del predicho\n", maximo
    printf "DLCO basal media: %.2f %% del predicho\n", suma/n
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** 1.000 disponibles; mínimo 25,00; máximo 120,00; media 74,02 % del predicho.

## 17. Tiempos de seguimiento

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="time_visit2" || $i=="time_visit3") nombre[i]=$i
  }
  next
}
{
  for(i in nombre) {
    valor=$i
    sub(/\r$/, "", valor)
    if(valor=="NA" || valor=="") continue
    valor=valor+0
    n[i]++
    suma[i]+=valor
    if(n[i]==1 || valor<minimo[i]) minimo[i]=valor
    if(n[i]==1 || valor>maximo[i]) maximo[i]=valor
  }
}
END {
  for(i in nombre) {
    print "\nVariable:", nombre[i]
    print "Datos disponibles:", n[i]+0
    if(n[i]>0) {
      printf "Mínimo: %.2f años\n", minimo[i]
      printf "Máximo: %.2f años\n", maximo[i]
      printf "Media: %.2f años\n", suma[i]/n[i]
    }
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

`continue` salta un ausente y sigue con la siguiente columna. Cada variable conserva su propio contador y suma.

**Resultado:** visita 2: n=1.000, mínimo 0,80, máximo 1,50, media 1,15 años. Visita 3: n=834, mínimo 1,64, máximo 2,94, media 2,29 años. Ambos tiempos se cuentan desde basal.

## 18. Función pulmonar en seguimiento

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="fvc_v2" || $i=="dlco_v2" || $i=="fvc_v3")
      nombre[i]=$i
  }
  next
}
{
  for(i in nombre) {
    valor=$i
    sub(/\r$/, "", valor)
    if(valor=="NA" || valor=="") continue
    valor=valor+0
    n[i]++
    suma[i]+=valor
    if(n[i]==1 || valor<minimo[i]) minimo[i]=valor
    if(n[i]==1 || valor>maximo[i]) maximo[i]=valor
  }
}
END {
  for(i in nombre) {
    print "\nVariable:", nombre[i]
    print "Datos disponibles:", n[i]+0
    if(n[i]>0) {
      printf "Mínimo: %.2f %% del predicho\n", minimo[i]
      printf "Máximo: %.2f %% del predicho\n", maximo[i]
      printf "Media: %.2f %% del predicho\n", suma[i]/n[i]
    }
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

| Variable | N | Mínimo | Máximo | Media |
|---|---:|---:|---:|---:|
| fvc_v2 | 1.000 | 29,10 | 120,00 | 76,80 |
| dlco_v2 | 1.000 | 15,00 | 120,00 | 68,88 |
| fvc_v3 | 834 | 25,00 | 120,00 | 70,88 |

Todas las unidades son % del predicho. La tercera visita resume un conjunto de pacientes distinto del total basal.

## 19. Describir delta_fvc

```bash
awk -F '\t' '
NR==1 {
  for(i=1;i<=NF;i++) {
    if($i=="delta_fvc") columna=i
  }
  next
}
{
  valor=$columna
  sub(/\r$/, "", valor)
  if(valor=="NA" || valor=="") next
  valor=valor+0
  n++
  suma+=valor
  if(n==1 || valor<minimo) minimo=valor
  if(n==1 || valor>maximo) maximo=valor
  if(valor<0) negativos++
  else if(valor>0) positivos++
  else ceros++
}
END {
  print "Datos disponibles:", n
  if(n>0) {
    printf "Mínimo: %.2f puntos porcentuales\n", minimo
    printf "Máximo: %.2f puntos porcentuales\n", maximo
    printf "Media: %.2f puntos porcentuales\n", suma/n
    print "Valores negativos:", negativos+0
    print "Valores cero:", ceros+0
    print "Valores positivos:", positivos+0
  }
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

**Resultado:** n=1.000; mínimo −48,20; máximo +22,50; media −10,50 puntos porcentuales. Negativos: 813; ceros: 2; positivos: 185.

El cambio no está anualizado. Un cambio negativo no equivale por sí solo a la etiqueta de progresión clínica. El máximo supera el +20 indicado en el diccionario.

## 20. Revisar más entradas del diccionario

Mostrar todas las entradas que no empiezan por `NPX_`:

```bash
awk -F '\t' 'NR==1 || $1 !~ /^NPX_/' reto_fibrosis_pulmonar_diccionario_variables.tsv
```

Contar las entradas proteicas:

```bash
awk -F '\t' '$1 ~ /^NPX_/ {n++} END {print "Proteínas en el diccionario:", n+0}' reto_fibrosis_pulmonar_diccionario_variables.tsv
```

Ver las últimas diez entradas:

```bash
tail -n 10 reto_fibrosis_pulmonar_diccionario_variables.tsv
```

**Resultado:** 2.944 entradas proteicas. Las descripciones mostradas indican mediciones NPX en log₂ y ausencia si están bajo el límite de detección. No permiten por sí solas establecer una correspondencia biológica precisa de todos los códigos.

## 21. Comparar nombres del dataset y del diccionario

```bash
awk -F '\t' '
FNR==NR {
  if(FNR==1) next
  nombre=$1
  sub(/\r$/, "", nombre)
  diccionario[nombre]++
  next
}
FNR==1 {
  for(i=1;i<=NF;i++) {
    nombre=$i
    sub(/\r$/, "", nombre)
    datos[nombre]++
  }
}
END {
  print "COLUMNAS SIN ENTRADA EN EL DICCIONARIO:"
  casos=0
  for(nombre in datos) {
    if(!(nombre in diccionario)) {
      print nombre
      casos++
    }
  }
  if(casos==0) print "Ninguna"
  print "\nENTRADAS DEL DICCIONARIO SIN COLUMNA:"
  casos=0
  for(nombre in diccionario) {
    if(!(nombre in datos)) {
      print nombre
      casos++
    }
  }
  if(casos==0) print "Ninguna"
  print "\nNOMBRES REPETIDOS:"
  casos=0
  for(nombre in datos) {
    if(datos[nombre]>1) {
      print "Dataset:", nombre, datos[nombre]
      casos++
    }
  }
  for(nombre in diccionario) {
    if(diccionario[nombre]>1) {
      print "Diccionario:", nombre, diccionario[nombre]
      casos++
    }
  }
  if(casos==0) print "Ninguno"
}' reto_fibrosis_pulmonar_diccionario_variables.tsv \
   reto_fibrosis_pulmonar_dataset_participantes.tsv
```

Lee primero el diccionario y luego la cabecera del dataset. `FNR` es el número de línea dentro del archivo actual; `NR` cuenta las líneas acumuladas.

**Resultado:** ninguna columna sin entrada, ninguna entrada sin columna y ningún nombre repetido. Verifica nombres, no la corrección de las descripciones.

## 22. Comprobar el cálculo de delta_fvc — versión completa corregida

```bash
awk -F '\t' '
function ausente(x) {
  return x=="NA" || x==""
}
NR==1 {
  for(i=1;i<=NF;i++) {
    nombre=$i
    sub(/\r$/, "", nombre)
    columna[nombre]=i
  }
  next
}
{
  basal=$(columna["fvc_basal"])
  v2=$(columna["fvc_v2"])
  v3=$(columna["fvc_v3"])
  delta=$(columna["delta_fvc"])
  sub(/\r$/, "", basal)
  sub(/\r$/, "", v2)
  sub(/\r$/, "", v3)
  sub(/\r$/, "", delta)
  if(ausente(basal) || ausente(delta)) {
    sin_comprobar++
    next
  }
  if(!ausente(v3)) {
    ultima=v3+0
    usan_v3++
  } else if(!ausente(v2)) {
    ultima=v2+0
    usan_v2++
  } else {
    sin_comprobar++
    next
  }
  esperado=ultima-(basal+0)
  diferencia=(delta+0)-esperado
  if(diferencia<0) diferencia=-diferencia
  comprobados++
  if(diferencia<=0.11) coinciden++
  else discrepancias++
  if(diferencia>maxima) maxima=diferencia
}
END {
  print "Pacientes comprobados:", comprobados+0
  print "Última medición utilizada: visita 3:", usan_v3+0
  print "Última medición utilizada: visita 2:", usan_v2+0
  print "Coinciden dentro de la tolerancia:", coinciden+0
  print "Discrepancias superiores a la tolerancia:", discrepancias+0
  print "Sin poder comprobar:", sin_comprobar+0
  printf "Mayor diferencia encontrada: %.4f puntos porcentuales\n", maxima
}' reto_fibrosis_pulmonar_dataset_participantes.tsv
```

Calcula visita 3 menos basal si existe la visita 3; en caso contrario, visita 2 menos basal. Compara esa resta con `delta_fvc`. La tolerancia de 0,11 puntos porcentuales admite pequeñas diferencias de redondeo y no es un umbral clínico.

**Resultado:** 1.000 comprobados; 834 usan visita 3 y 166 visita 2; 1.000 coincidencias; cero discrepancias; cero sin comprobar; mayor diferencia 0,0000 a cuatro decimales.


## 23. Consultar R en MareNostrum

Estos comandos consultan el entorno; todavía no ejecutan un análisis en R:

```bash
pwd
module avail R
command -v Rscript
```

La salida mostró `R/4.3.2` como módulo predeterminado entre las versiones disponibles. `command -v Rscript` no mostró ruta, por lo que no estaba disponible en ese entorno de terminal.

Los scripts posteriores de preparación en R y envío mediante `sbatch` constituyen otra fase: no forman parte de los comandos de exploración recopilados aquí. En la conversación no se confirmó su ejecución.
