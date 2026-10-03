#!/bin/bash
#SBATCH --job-name=fibrosis_var
#SBATCH --account=nct_391
#SBATCH --qos=gp_training
#SBATCH --reservation=RespiraHackathonGpp
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --time=00:10:00
#SBATCH --output=control_calidad/variacion_%j.out
#SBATCH --error=control_calidad/variacion_%j.err

set -e

cd "/gpfs/scratch/nct_391/nct01208/fibrosis/DATOS FIBROSIS PULMONAR/Datos trabajo/analisis_variacion"

module load R/4.3.2

export OMP_NUM_THREADS=1
export OPENBLAS_NUM_THREADS=1
export MKL_NUM_THREADS=1

Rscript --vanilla control_calidad/variacion_proteinas.R
