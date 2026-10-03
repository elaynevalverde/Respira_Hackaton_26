#!/bin/bash
#SBATCH --job-name=prog_ila
#SBATCH --output=modelo_progresiva/progresiva_%j.out
#SBATCH --error=modelo_progresiva/progresiva_%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:30:00
#SBATCH --account=nct_391
#SBATCH --qos=gp_training
#SBATCH --reservation=RespiraHackathonGpp

module use /apps/GPP/modulefiles/environment
module load intel
module load R/4.3.2

Rscript modelo_progresiva/modelo_progresiva_ila.R
