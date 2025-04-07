#!/bin/bash


################## filter vcf to remove rows where all GT are homozygous ref ##################
input="../o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf"
# compress and index
bgzip $input
tabix -p vcf ${input}.gz
# filter
bcftools view -i 'COUNT(GT!="0/0")>0' "${input}.gz" -Oz -o "${input%.*}_alt.vcf.gz"

################## split vcf into groups ##################
input="../o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered_alt.vcf.gz"
output_path=../o33530_KI_vcfs/

while IFS=: read -r group samples; do
    group=$(echo "$group" | xargs)  # trim whitespace
    sample_list=$(echo "$samples" | tr ',' '\n')
    
    # Write samples to a temporary file
    tmp_file=$(mktemp)
    echo "$sample_list" > "$tmp_file"
    
    # Create group-specific VCF
    bcftools view -S "$tmp_file" -Oz -o "${output_path}/${group}.vcf.gz" "${input}" --threads 12
    
    # Index the new VCF
    tabix -p vcf "${output_path}/${group}.vcf.gz"

    echo "Created ${group}.vcf.gz"
    
    rm "${tmp_file}"
done < ../groups.txt