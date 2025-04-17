#!/bin/bash

# for chr in {1..22} X; do
#   wget https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/release/20130502/ALL.chr${chr}.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz
#   wget https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/release/20130502/ALL.chr${chr}.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz.tbi
#   bcftools view -v snps ALL.chr${chr}.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz -Oz -o snps.chr${chr}.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz
# done

# wget https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/release/20130502/ALL.chrX.phase3_shapeit2_mvncall_integrated_v1c.20130502.genotypes.vcf.gz
# wget https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/release/20130502/ALL.chrX.phase3_shapeit2_mvncall_integrated_v1c.20130502.genotypes.vcf.gz.tbi
# bcftools view -v snps ALL.chrX.phase3_shapeit2_mvncall_integrated_v1c.20130502.genotypes.vcf.gz -Oz -o snps.chrX.phase3_shapeit2_mvncall_integrated_v1c.20130502.genotypes.vcf.gz

for chr in {1..22}; do
  tabix -p vcf snps.chr${chr}.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz
done

tabix -p vcf snps.chrX.phase3_shapeit2_mvncall_integrated_v1c.20130502.genotypes.vcf.gz


bcftools concat -Oz -o snps_merged.vcf.gz \
  snps.chr1.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr2.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr3.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr4.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr5.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr6.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr7.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr8.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr9.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr10.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr11.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr12.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr13.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr14.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr15.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr16.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr17.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr18.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr19.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr20.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr21.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chr22.phase3_shapeit2_mvncall_integrated_v5b.20130502.genotypes.vcf.gz \
  snps.chrX.phase3_shapeit2_mvncall_integrated_v1c.20130502.genotypes.vcf.gz
bcftools index snps_merged.vcf.gz