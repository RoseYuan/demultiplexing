#!/bin/bash

# Use singularity to run bcftools and htslib
container_bcftools="singularity exec containers/bcftools_1.21.sif"
container_htslib="singularity exec containers/htslib_1.14.sif"

################## filter vcf to remove rows where all GT are homozygous ref ##################
# input="${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs_imputed/imputed_all_pool.vcf"
input="${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs_imputed/imputed_lean_pool.vcf"
# input="${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs_imputed/imputed_stable_pool.vcf"
# input="${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs_imputed/imputed_regain_pool.vcf"
# compress and index
if [ ! -f "${input}.gz" ]; then
  ${container_htslib} bgzip $input
  ${container_htslib} tabix -p vcf ${input}.gz
fi
# filter
${container_bcftools} bcftools view -i 'COUNT(GT!="0/0")>0' "${input}.gz" -Oz -o "${input%.*}_alt.unsorted.vcf.gz"

# Sort the VCF by chromosome and position, and reformat the header
unsorted_vcf="${input%.*}_alt.unsorted.vcf.gz"
old_header_vcf="${input%.*}_alt.sorted.old.vcf.gz"
new_header_vcf="${input%.*}_alt.vcf.gz"

(zgrep "^#" $unsorted_vcf; zgrep -v "^#" $unsorted_vcf | sort -k1,1V -k2,2n) | ${container_htslib} bgzip > $old_header_vcf

zgrep "^##contig=" $old_header_vcf | grep -E "ID=chr([1-9]|1[0-9]|2[0-2]|X|Y)," | sort -t= -k3,3V > filtered_contigs.txt

zgrep "^#" $old_header_vcf | awk '
  /^##contig=/ { next; }
  /^#CHROM/ { chrom_line = $0; next; }
  { print; }
  END { while ((getline < "filtered_contigs.txt") > 0) print; print chrom_line; }
' > header_fixed.txt

${container_bcftools} bcftools reheader -h header_fixed.txt -o $new_header_vcf $old_header_vcf
rm $unsorted_vcf $old_header_vcf

# Index the sorted VCF
${container_htslib} tabix -p vcf $new_header_vcf