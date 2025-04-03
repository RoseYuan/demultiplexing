input=../o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf
output_path=../o33530_KI_vcfs/
while read group individuals; do
    bcftools view -s $individuals -o $output_path/$group.vcf -O v --threads 10 $input
done < ../groups.txt