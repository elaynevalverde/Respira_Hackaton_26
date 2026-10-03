#!/bin/bash
#SBATCH --job-name=clin_prot
#SBATCH --output=modelos_combinados/combinado_%j.out
#SBATCH --error=modelos_combinados/combinado_%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:30:00
#SBATCH --account=nct_391
#SBATCH --qos=gp_training
#SBATCH --reservation=RespiraHackathonGpp

module use /apps/GPP/modulefiles/environment
module load intel
module load R/4.3.2

Rscript modelos_combinados/modelo_combinado_clinico_proteinas.R
