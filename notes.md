# Files
```
cp ../../../_Projects/Human_AT/KarolinskaCohort/GSP_GDA/samplesheet_GDA_241009.csv .
cp ../../../_Projects/Human_AT/KarolinskaCohort/GSP_GDA/'Samples Table.txt' .
cp ../../../_Projects/Human_AT/KarolinskaCohort/GSP_GDA/vcf/from_plink_GRh38_only_chr_snps_filtered.vcf ./o33530_KI_vcfs
```

# Merging
Troubleshooting:


# Split non-imputed vcf
The groups.txt is generated manually from `KI_respond_rg_st_subset.xlsx`.

# vcf file analysis
## Basic stats
```
bcftools stats o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf > vcf_stats.txt
plot-vcfstats -p plots/ vcf_stats.txt
```
Misreport by bcftools stats on Allele Frequency Distribution and Singleton Stats (SiS) due to the lack of AF information in the vcf file.

```
bcftools query -f '[%GT\t]\n' o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf | awk '{ c=0; for (i=1; i<=NF; i++) if ($i=="0/1" || $i=="1/0" || $i=="1/1") c++; print c }' | sort | uniq -c
```
gives the following output:
```
1029671 0
 123815 1
  28732 10
  28879 11
  27905 12
  28532 13
  30110 14
  34039 15
  45667 16
  82274 2
  62145 3
  50064 4
  42765 5
  37870 6
  33923 7
  31914 8
  29525 9
  ```

  ```
  plink --vcf o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf --make-bed --out plink/data
  plink --bfile plink/data --pca --out plink/pca_result
  ```
# For each merged bam, get the barcode after QC

# containers
```
singularity pull samtools_1.18.sif docker://staphb/samtools:1.18
singularity pull docker://staphb/bcftools:1.21
singularity pull docker://staphb/htslib:1.14
```

# Execution
```
sbatch -c 10 --time=04:00:00 --mem-per-cpu=8092 --wrap="snakemake --jobs 10 --profile profiles/slurm"
```