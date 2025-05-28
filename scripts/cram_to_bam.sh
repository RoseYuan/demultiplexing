#!/bin/bash

container_samtools="singularity exec -B /scratch,$WORK/data/siluo/demultiplexing/,$PUBLIC/4All/BioInfo/Annotation/Homo_sapiens/GENCODE_GRCh38.p13/ containers/samtools_1.18.sif" 
fasta_path="$PUBLIC/4All/BioInfo/Annotation/Homo_sapiens/GENCODE_GRCh38.p13/genome.fa"
cram_files=(
    # "$WORK/data/siluo/demultiplexing/Basel/o38116_CellRangerCount_2025-03-27--09-23-16/S156_02/possorted_genome_bam.cram"
    "$WORK/data/siluo/demultiplexing/cohortM/o38116_CellRangerCount_2025-03-27--09-21-15/S156_07/possorted_genome_bam.cram"
    "$WORK/data/siluo/demultiplexing/cohortM/o38116_CellRangerCount_2025-03-27--09-21-15/S156_08/possorted_genome_bam.cram"
    # "$WORK/data/siluo/demultiplexing/L1/o38116_CellRangerCount_2025-03-27--09-20-22/S156_01/possorted_genome_bam.cram"
)

for cram_file_path in "${cram_files[@]}"; do
  if [[ -f "$cram_file_path" ]]; then
    echo "Processing file: $cram_file_path"
    bam_file_path="${cram_file_path%.cram}.bam"
    ${container_samtools} samtools view -T ${fasta_path} -b -o ${bam_file_path} ${cram_file_path} -@ 8
  else
    echo "File not found: $cram_file_path"
  fi
done