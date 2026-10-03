#!/bin/bash
#SBATCH --job-name=clinico_basal
#SBATCH --account=nct_391
#SBATCH --qos=gp_training
#SBATCH --reservation=RespiraHackathonGpp
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:05:00
#SBATCH --output=modelos_clinicos/clinico_%j.out
#SBATCH --error=modelos_clinicos/clinico_%j.err

set -e

cd "/gpfs/scratch/nct_391/nct01208/fibrosis/DATOS FIBROSIS PULMONAR/Datos trabajo"

module use /apps/GPP/modulefiles/environment
module load intel
module load R/4.3.2

Rscript --vanilla modelos_clinicos/modelo_clinico_basal.R
