# #!/bin/bash

# # Directory where your BAM files are located
# bam_dir="o33530_CellRangerCount_2025-02-26--00-57-38"  # Change this to the path of your BAM files if not in the current directory

# # Iterate over all BAM files in the directory
# for bam_file in "$bam_dir"/*/*.bam; do
#   # Check if the file exists and is a regular file
#   if [ -f "$bam_file" ]; then
#     echo "Checking integrity of $bam_file..."
#     samtools quickcheck "$bam_file"
#     if [ $? -eq 0 ]; then
#       echo "$bam_file passed integrity check."
#     else
#       echo "$bam_file failed integrity check."
#     fi
#   fi
# done

#!/bin/bash

# List of BAM files to merge (replace with your actual list or use * for all BAM files in the directory)
bam_files=("o33530_CellRangerCount_2025-02-26--00-57-38/335301_02-S186_02_hsscAT_St_t0_i_KI/possorted_genome_bam.bam" \
"o33530_CellRangerCount_2025-02-26--00-57-38/335301_01-S186_01_hsscAT_St_t0_ni_KI/possorted_genome_bam.bam" \
"o33530_CellRangerCount_2025-02-26--00-57-38/335301_05-S186_05_hsscAT_St_t1_ni_KI/possorted_genome_bam.bam" \
"o33530_CellRangerCount_2025-02-26--00-57-38/335301_11-S186_11_hsscAT_St_t2_ni_KI/possorted_genome_bam.bam" \
"o33530_CellRangerCount_2025-02-26--00-57-38/335301_06-S186_06_hsscAT_St_t1_i_KI/possorted_genome_bam.bam" \
"o33530_CellRangerCount_2025-02-26--00-57-38/335301_12-S186_12_hsscAT_St_t2_i_KI/possorted_genome_bam.bam")

intermediate_dir="processed_data/merged_bams"
final_merged="$intermediate_dir/merged_final.bam"

# Step 1: Merge BAM files in pairs
intermediate_files=()
pair_index=1

for (( i=0; i<${#bam_files[@]}; i+=2 )); do
  bam1="${bam_files[i]}"
  bam2="${bam_files[i+1]}"
  merged_pair="$intermediate_dir/merged_pair_${pair_index}.bam"

  if [ -z "$bam2" ]; then
    # If bam2 is empty (odd number of files), just copy bam1
    cp "$bam1" "$merged_pair"
    echo "Only one file in last pair: copying $bam1 to $merged_pair"
  else
    echo "Merging pair: $bam1 + $bam2 → $merged_pair"
    samtools merge -@ 12 -o "$merged_pair" "$bam1" "$bam2"
    if [ $? -ne 0 ]; then
      echo "❌ Error merging $bam1 and $bam2"
      exit 1
    fi
  fi

  intermediate_files+=("$merged_pair")
  ((pair_index++))
done

# Step 2: Merge all intermediate merged files into the final BAM
echo "Merging all intermediate files into final output: $final_merged"
samtools merge -@ 12 -o "$final_merged" "${intermediate_files[@]}"
if [ $? -ne 0 ]; then
  echo "❌ Error in final merge."
  exit 1
else
  echo "✅ Final BAM created: $final_merged"
fi