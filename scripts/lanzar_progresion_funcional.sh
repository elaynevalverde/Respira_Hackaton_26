#!/bin/bash
#SBATCH --job-name=fibrosis_prog
#SBATCH --account=nct_391
#SBATCH --qos=gp_training
#SBATCH --reservation=RespiraHackathonGpp
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:05:00
#SBATCH --output=progresion_funcional_%j.out
#SBATCH --error=progresion_funcional_%j.err

set -e
cd "/gpfs/scratch/nct_391/nct01208/fibrosis/DATOS FIBROSIS PULMONAR/Datos trabajo"
module load R/4.3.2
Rscript --vanilla progresion_funcional.R
