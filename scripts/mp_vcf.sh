#!/bin/bash

# Use singularity to run bcftools and htslib
container_bcftools="singularity exec -B /scratch containers/bcftools_1.21.sif"
container_htslib="singularity exec -B /scratch containers/htslib_1.14.sif"

################## filter vcf to remove rows where all GT are homozygous ref ##################
input="${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf"
# compress and index
# ${container_htslib} bgzip $input
# ${container_htslib} tabix -p vcf ${input}.gz
# filter
${container_bcftools} bcftools view -i 'COUNT(GT!="0/0")>0' "${input}.gz" -Oz -o "${input%.*}_alt.unsorted.vcf.gz"

# Sort the VCF by chromosome and position
${container_bcftools} bcftools sort -Oz -o "${input%.*}_alt.vcf.gz" "${input%.*}_alt.unsorted.vcf.gz"
# rm "${input%.*}_alt.unsorted.vcf.gz"
# Index the sorted VCF
${container_htslib} tabix -p vcf "${input%.*}_alt.vcf.gz"

################## split vcf into groups ##################
input="${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered_alt.vcf.gz"
output_path=${PUBLIC}/SiyuanLuo/projects/demultiplexing/o33530_KI_vcfs

while IFS=: read -r group samples; do
    group=$(echo "$group" | xargs)  # trim whitespace
    sample_list=$(echo "$samples" | tr ',' '\n')
    
    # Write samples to a temporary file
    tmp_file=$(mktemp)
    echo "$sample_list" > "$tmp_file"
    
    # Create group-specific VCF (unsorted)
    unsorted_vcf="${output_path}/${group}.unsorted.vcf.gz"
    sorted_vcf="${output_path}/${group}.vcf.gz"

    ${container_bcftools} bcftools view -S "$tmp_file" -Oz -o "$unsorted_vcf" "${input}" --threads 12
    
    # Sort the VCF by chromosome and position
    ${container_bcftools} bcftools sort -Oz -o "$sorted_vcf" "$unsorted_vcf"

    # Index the sorted VCF
    ${container_htslib} tabix -p vcf "$sorted_vcf"

    echo "Created and sorted ${group}.vcf.gz"
    
    rm "${tmp_file}" "$unsorted_vcf"
done < ${PUBLIC}/SiyuanLuo/projects/demultiplexing/groups.txt