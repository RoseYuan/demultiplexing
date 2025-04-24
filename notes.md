# Useful files
```
cp ../../../_Projects/Human_AT/KarolinskaCohort/GSP_GDA/samplesheet_GDA_241009.csv .
cp ../../../_Projects/Human_AT/KarolinskaCohort/GSP_GDA/'Samples Table.txt' .
cp ../../../_Projects/Human_AT/KarolinskaCohort/GSP_GDA/vcf/from_plink_GRh38_only_chr_snps_filtered.vcf ./o33530_KI_vcfs
```

# Merging BAM
Troubleshooting: running out of RAM on local machine. Setting things up on Euler.

# Split non-imputed vcf
The groups.txt is generated manually from `KI_respond_rg_st_subset.xlsx`.
```
sbatch --time=04:00:00 --mem-per-cpu=8092 --wrap="bash scripts/mp_vcf.sh 2>&1 | tee logs/split_vcf.2025.04.09.log"
```
# Merge imputed vcf
```
bcftools merge o33530_KI_vcfs_imputed/imputed_lean_pool.vcf.gz o33530_KI_vcfs_imputed/imputed_regain_pool.vcf.gz o33530_KI_vcfs_imputed/imputed_stable_pool.vcf.gz -o o33530_KI_vcfs_imputed/imputed_all_pool.vcf.gz -O z

bcftools sort o33530_KI_vcfs_imputed/imputed_all_pool.vcf.gz -o o33530_KI_vcfs_imputed/imputed_all_pool.sorted.vcf.gz -O z

tabix -p vcf o33530_KI_vcfs_imputed/imputed_all_pool.sorted.vcf.gz
```

# vcf file analysis
## Basic stats
```
bcftools stats o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf > vcf_stats.txt
plot-vcfstats -p plots/ vcf_stats.txt
```
Mis-report by `bcftools stats` on Allele Frequency Distribution and Singleton Stats (SiS) due to the lack of AF information in the vcf file.

```
bcftools query -f '[%GT\t]\n' o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf | awk '{ c=0; for (i=1; i<=NF; i++) if ($i=="0/1" || $i=="1/0" || $i=="1/1") c++; print c }' | sort | uniq -c
```
gives the following output about the frequency of each SNPs in the cohort:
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
Try PCA analysis:
  ```
  plink --vcf o33530_KI_vcfs/from_plink_GRh38_only_chr_snps_filtered.vcf --make-bed --out plink/data
  plink --bfile plink/data --pca --out plink/pca_result
  ```
# For each merged bam, get the barcode after QC
```
bash scripts/mp_bam.sh 2>&1 | tee logs/merge_barcodes.2025.04.08.log
bash scripts/mp_bam.sh 2>&1 | tee logs/merge_new_barcodes.2025.04.09.log
```
There are duplicated barcodes! 

Solution: for the merged bam files, add a new tag "XT" that combines the barcode and original file name, and use this tag for demultiplexing, e.g. by specifying the --tag-group XT in demuxlet.
```
# add XT tags
sbatch -c 10 --time=24:00:00 --mem-per-cpu=10240 --wrap="singularity exec -B /scratch containers/pysam_0.18.0.sif python scripts/add_xt_tag.py $PUBLIC/SiyuanLuo/projects/demultiplexing/processed_data/merged_bams/lean.bam"
sbatch -c 10 --time=24:00:00 --mem-per-cpu=10240 --wrap="singularity exec -B /scratch containers/pysam_0.18.0.sif python scripts/add_xt_tag.py $PUBLIC/SiyuanLuo/projects/demultiplexing/processed_data/merged_bams/regain.bam"
sbatch -c 10 --time=24:00:00 --mem-per-cpu=10240 --wrap="singularity exec -B /scratch containers/pysam_0.18.0.sif python scripts/add_xt_tag.py $PUBLIC/SiyuanLuo/projects/demultiplexing/processed_data/merged_bams/stable.bam"
```

Get new barcodes:
```
bash scripts/mp_bam.sh 2>&1 | tee logs/merge_new_barcodes.2025.04.09.log
```

Compress:
```
gzip -c processed_data/merged_bams/lean_barcodes.tsv > processed_data/merged_bams/lean_barcodes.tsv.gz
```

# Containers used
```
singularity pull samtools_1.18.sif docker://staphb/samtools:1.18
singularity pull docker://staphb/bcftools:1.21
singularity pull docker://staphb/htslib:1.14
singularity pull docker://kdgosik/demuxlet
```
Also from [here](https://demultiplexing-doublet-detecting-docs.readthedocs.io/en/latest/Installation.html)

# Execution
```
sbatch -c 10 --time=04:00:00 --mem-per-cpu=8092 --wrap="snakemake --jobs 10 --profile profiles/slurm"
sbatch -c 10 --time=24:00:00 --mem-per-cpu=8092 --wrap="snakemake --jobs 10 --profile profiles/slurm" # 8G
sbatch -c 24 --time=72:00:00 --mem-per-cpu=20480 --wrap="snakemake --jobs 10 --profile profiles/slurm" # 20G
```
## big memory
```
sbatch -c 8 --time=24:00:00 --mem-per-cpu=102400 --wrap="snakemake --jobs 8 --profile profiles/slurm" # 100G
sbatch -c 8 --time=72:00:00 --mem-per-cpu=40960 --wrap="snakemake --jobs 8 --profile profiles/slurm" # 40G
```
## Other test runs
```
sbatch -c 10 --time=24:00:00 --mem-per-cpu=8092 --wrap="singularity exec -B /scratch containers/samtools_1.18.sif 

samtools sort -@ 10 -o $PUBLIC/SiyuanLuo/projects/demultiplexing/processed_data/merged_bams/lean.bam $PUBLIC/SiyuanLuo/projects/demultiplexing/processed_data/merged_bams/lean.unsorted.bam 2> logs/sort_lean.bam.log"
```

## Test souporcell
```
singularity exec containers/souporcell_release.sif souporcell_pipeline.py -i o33530_CellRangerCount_2025-02-25--20-13-55/335301_10-S186_10_hsscAT_Lean_i_KI/possorted_genome_bam.bam -b o33530_CellRangerCount_2025-02-25--20-13-55/335301_10-S186_10_hsscAT_Lean_i_KI/filtered_feature_bc_matrix/barcodes.tsv.gz -f ../../softwares/reference_data/hg38.fa -t 12 -o benchmark_res/demuxafy_souporcell/imputed0/lean/k8 -k 8 2>&1 | tee logs/test_souporcell.2025.04.10.log

singularity exec containers/souporcell_release.sif souporcell_pipeline.py -i processed_data/processed_bams/lean.bam -b processed_data/processed_bams/lean_barcodes.tsv.gz -f ../../softwares/reference_data/hg38.fa -t 8 -o benchmark_res/souporcell/regain/k10 -k 10 2>&1 | tee logs/demultiplexing/souporcell/regain/k10.log

singularity exec containers/Demuxafy.sif Assign_Indiv_by_Geno.R \
        -r o33530_KI_vcfs/lean.vcf.gz \
        -c benchmark_res/souporcell/lean/k10/cluster_genotypes.vcf \
        -o benchmark_res/demuxafy_souporcell/imputed0/lean/k10/ 2> logs/demultiplexing/demuxafy_souporcell/imputed0/lean/k10_Demuxafy.log

singularity exec containers/souporcell_release.sif souporcell_pipeline.py -i processed_data/processed_bams/regain.bam -b processed_data/processed_bams/regain_barcodes.tsv.gz -f ../../softwares/reference_data/hg38.fa -t 10 -o benchmark_res/souporcell/regain/k4 -k 4 2>&1 | tee logs/demultiplexing/souporcell/regain/k4.log

singularity exec containers/Demuxafy.sif Assign_Indiv_by_Geno.R \
        -r o33530_KI_vcfs/regain.vcf.gz \
        -c benchmark_res/souporcell/regain/k4/cluster_genotypes.vcf \
        -o benchmark_res/demuxafy_souporcell/imputed0/regain/k4/ 2> logs/demultiplexing/demuxafy_souporcell/imputed0/regain/k4_Demuxafy.log

singularity exec containers/souporcell_release.sif souporcell_pipeline.py -i processed_data/processed_bams/stable.bam -b processed_data/processed_bams/stable_barcodes.tsv.gz -f ../../softwares/reference_data/hg38.fa -t 10 -o benchmark_res/souporcell/stable/k4 -k 4 2>&1 | tee logs/demultiplexing/souporcell/stable/k4.log

singularity exec containers/Demuxafy.sif Assign_Indiv_by_Geno.R \
        -r o33530_KI_vcfs/stable.vcf.gz \
        -c benchmark_res/souporcell/stable/k4/cluster_genotypes.vcf \
        -o benchmark_res/demuxafy_souporcell/imputed0/stable/k4/ 2> logs/demultiplexing/demuxafy_souporcell/imputed0/stable/k4_Demuxafy.log
```

## Test souporcell_gt
```
zcat o33530_KI_vcfs/stable.vcf.gz > tmp.vcf
bcftools query -l tmp.vcf | tr '\n' ' '

sbatch -c 10 --time=24:00:00 --mem-per-cpu=8092 --wrap="singularity exec -B /scratch containers/souporcell_release.sif souporcell_pipeline.py         -i processed_data/processed_bams/stable.bam         -b processed_data/processed_bams/stable_barcodes.tsv.gz -f reference_data/hg38.fa         -t 10 -o benchmark_res/souporcell_gt/imputed0/stable/k4         --known_genotypes tmp.vcf         --known_genotypes_sample_names 1_6791 2_6765 5_6350 8_6753 -k 4 2>&1 | tee logs/demultiplexing/souporcell_gt/imputed0/stable/k4.log"

sbatch -c 10 --time=24:00:00 --mem-per-cpu=8092 --wrap="\
singularity exec -B /scratch \
    --env CC=/usr/bin/gcc --env CXX=/usr/bin/g++ \
    containers/souporcell_release.sif \
    souporcell_pipeline.py \
        -i processed_data/processed_bams/stable.bam \
        -b processed_data/processed_bams/stable_barcodes.tsv.gz \
        -f reference_data/hg38.fa \
        -t 10 \
        -o benchmark_res/souporcell_gt/imputed0/stable/k4 \
        --known_genotypes tmp.vcf \
        --known_genotypes_sample_names 1_6791 2_6765 5_6350 8_6753 \
        -k 4 2>&1 | tee logs/demultiplexing/souporcell_gt/imputed0/stable/k4.log"


sbatch -c 50 --time=72:00:00 --mem-per-cpu=8092 --tmp=50g --wrap="snakemake --jobs 50 --profile profiles/slurm"
```

## cancel
sbatch --time=4:00:00 --wrap="snakemake --profile profiles/slurm --unlock"


## Check the ordering of the bam file and vcf file
```
samtools view -s 0.05 <bam> | awk '{print $3}' | grep -v '*' | uniq
bcftools view <_.vcf.gz> | awk '{print $1}' | uniq
```

## Test vireo
```
singularity exec containers/Demuxafy.sif cellsnp_pileup.py \
          -s processed_data/processed_bams/regain.bam \
          -b processed_data/processed_bams/regain_barcodes.tsv.gz \
          -O benchmark_res/demuxafy_vireo/regain/k4 \
          -R ../../softwares/reference_data/genome1K.phase3.SNP_AF5e2.chr1toX.withchr.hg38.vcf.gz \
          -p 10 \
          --minMAF 0.1 \
          --minCOUNT 10 \
          --cellTAG CB \
          --UMItag UB \
          --gzip True && \
        singularity exec containers/Demuxafy.sif vireo \
          -c benchmark_res/demuxafy_vireo/regain/k4 \
          -o benchmark_res/demuxafy_vireo/regain/k4 \
          -p 6 \
          -N 4 \
          --callAmbientRNAs 2>&1 | tee logs/demultiplexing/demuxafy_vireo/regain/k4.log

singularity exec containers/Demuxafy.sif Assign_Indiv_by_Geno.R \
        -r o33530_KI_vcfs/regain.vcf.gz \
        -c benchmark_res/demuxafy_vireo/regain/k4/GT_donors.vireo.vcf.gz \
        -o benchmark_res/demuxafy_vireo/regain/k4/imputed0/Genotype_ID_key.txt 2>&1 | tee logs/demultiplexing/demuxafy_vireo/imputed0/regain/k4_Demuxafy.log


singularity exec containers/Demuxafy.sif cellsnp_pileup.py \
          -s processed_data/processed_bams/regain.bam \
          -b processed_data/processed_bams/regain_barcodes.tsv.gz \
          -O benchmark_res/vireo_gt/imputed0/regain/k4 \
          -R o33530_KI_vcfs/regain.vcf.gz \
          -p 6 \
          --minMAF 0.1 \
          --minCOUNT 10 \
          --cellTAG CB \
          --UMItag UB \
          --gzip True && \
        singularity exec containers/Demuxafy.sif vireo \
          -c benchmark_res/vireo_gt/imputed0/regain/k4 \
          -d o33530_KI_vcfs/regain.vcf.gz \
          -o benchmark_res/vireo_gt/imputed0/regain/k4 \
          -p 10 \
          -N 4 \
          -t GT \
          --callAmbientRNAs --forceLearnGT 2>&1 | tee logs/demultiplexing/vireo_gt/imputed0/regain/k4.log
```

## Copy to Euler
```
sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="./scripts/copy_with_exclusions.sh $PUBLIC/SiyuanLuo/projects/demultiplexing $WORK/data/siluo/demultiplexing 2>&1 | tee logs/cp_to_euler.log"

sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="bash ./scripts/cp_to_Euler.sh $PUBLIC/SiyuanLuo/projects/demultiplexing $WORK/data/siluo 2>&1 | tee logs/cp_to_euler_4.log"

sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="bash ./scripts/cp_to_Euler.sh $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/demuxafy_souporcell/imputed0/lean/k8/ $WORK/data/siluo/demultiplexing/benchmark_res/demuxafy_souporcell/imputed0/lean/k8 2>&1 | tee logs/cp_to_euler_5.log"

sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="rsync -avm $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/demuxafy_souporcell/imputed0/ $WORK/data/siluo/demultiplexing/benchmark_res/demuxafy_souporcell/imputed0 2>&1 | tee logs/cp_to_euler_7.log"

sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="rsync -avm $WORK/data/siluo/demultiplexing/benchmark_res/demuxafy_vireo $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/ 2>&1 | tee logs/cp_to_euler_8.log"

sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="rsync -avm rsync -avm $WORK/data/siluo/demultiplexing/benchmark_res/vireo $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/ 2>&1 | tee logs/cp_to_euler_9.log"

sbatch -c 4 --time=12:00:00 --mem-per-cpu=8092 --wrap="bash ./scripts/cp_to_Euler.sh 2>&1 | tee logs/cp_to_euler_10.log"

cp -r $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/vireo_gt/ $WORK/data/siluo/demultiplexing/benchmark_res/

cp -r $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/vireo/ $WORK/data/siluo/demultiplexing/benchmark_res/

cp -r $PUBLIC/SiyuanLuo/projects/demultiplexing/benchmark_res/demuxafy_vireo/ $WORK/data/siluo/demultiplexing/benchmark_res/
```

## change vcf genome chromosome notion
```
bcftools annotate --rename-chrs map.txt -O z -o ../../softwares/reference_data/genome1K.phase3.SNP_AF5e2.chr1toX.withchr.hg38.vcf.gz ../../softwares/reference_data/genome1K.phase3.SNP_AF5e2.chr1toX.hg38.vcf.gz
```

# Cell barcode tag in bam files
souporcell/vartrix doesn't support different cell tags, remake bam with cell tag as CB.


# Others
Previous code: `~/public/_Projects/Murcia_AT_response/scripts/genotype_array_processing`