#!/bin/bash
#SBATCH --job-name=comp_ila
#SBATCH --output=modelo_progresiva/comparacion_%j.out
#SBATCH --error=modelo_progresiva/comparacion_%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:30:00
#SBATCH --account=nct_391
#SBATCH --qos=gp_training
#SBATCH --reservation=RespiraHackathonGpp

module use /apps/GPP/modulefiles/environment
module load intel
module load R/4.3.2

Rscript modelo_progresiva/comparar_clinica_firma.R
