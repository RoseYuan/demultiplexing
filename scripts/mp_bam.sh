#!/bin/bash

################## check bam file integrity ##################
# # Directory where your BAM files are located
# bam_dir="o33530_CellRangerCount_2025-02-26--00-57-38" 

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

################## merge pairs ################################

# # List of BAM files to merge (replace with your actual list or use * for all BAM files in the directory)
# bam_files=("o33530_CellRangerCount_2025-02-26--00-57-38/335301_02-S186_02_hsscAT_St_t0_i_KI/possorted_genome_bam.bam" \
# "o33530_CellRangerCount_2025-02-26--00-57-38/335301_01-S186_01_hsscAT_St_t0_ni_KI/possorted_genome_bam.bam" \
# "o33530_CellRangerCount_2025-02-26--00-57-38/335301_05-S186_05_hsscAT_St_t1_ni_KI/possorted_genome_bam.bam" \
# "o33530_CellRangerCount_2025-02-26--00-57-38/335301_11-S186_11_hsscAT_St_t2_ni_KI/possorted_genome_bam.bam" \
# "o33530_CellRangerCount_2025-02-26--00-57-38/335301_06-S186_06_hsscAT_St_t1_i_KI/possorted_genome_bam.bam" \
# "o33530_CellRangerCount_2025-02-26--00-57-38/335301_12-S186_12_hsscAT_St_t2_i_KI/possorted_genome_bam.bam")

# intermediate_dir="processed_data/merged_bams"
# final_merged="$intermediate_dir/merged_final.bam"

# # Step 1: Merge BAM files in pairs
# intermediate_files=()
# pair_index=1

# for (( i=0; i<${#bam_files[@]}; i+=2 )); do
#   bam1="${bam_files[i]}"
#   bam2="${bam_files[i+1]}"
#   merged_pair="$intermediate_dir/merged_pair_${pair_index}.bam"

#   if [ -z "$bam2" ]; then
#     # If bam2 is empty (odd number of files), just copy bam1
#     cp "$bam1" "$merged_pair"
#     echo "Only one file in last pair: copying $bam1 to $merged_pair"
#   else
#     echo "Merging pair: $bam1 + $bam2 → $merged_pair"
#     samtools merge -@ 12 -o "$merged_pair" "$bam1" "$bam2"
#     if [ $? -ne 0 ]; then
#       echo "❌ Error merging $bam1 and $bam2"
#       exit 1
#     fi
#   fi

#   intermediate_files+=("$merged_pair")
#   ((pair_index++))
# done

# # Step 2: Merge all intermediate merged files into the final BAM
# echo "Merging all intermediate files into final output: $final_merged"
# samtools merge -@ 12 -o "$final_merged" "${intermediate_files[@]}"
# if [ $? -ne 0 ]; then
#   echo "❌ Error in final merge."
#   exit 1
# else
#   echo "✅ Final BAM created: $final_merged"
# fi

################## get filtered barcodes for each merged bam ###############
# CONFIG_FILE="configs/config.yaml"
# OUTPUT_DIR="processed_data/merged_bams"

# # Function to count duplicates in a list
# count_duplicates() {
#   file=$1
#   total=$(wc -l < "$file")
#   uniq_count=$(sort "$file" | uniq | wc -l)
#   echo $((total - uniq_count))
# }

# # Function to merge barcodes
# merge_barcodes() {
#   group_name=$1
#   echo "🔹 Processing group: $group_name"

#   # Temporary directory to store intermediate files
#   temp_dir=$(mktemp -d)
#   merged_file="${OUTPUT_DIR}/${group_name}_barcodes.tsv"

#   # Get all directory paths for this group
#   dirs=$(yq eval ".GROUP_DIR.${group_name}[]" "$CONFIG_FILE")

#   group_all_barcodes="$temp_dir/all_barcodes.tsv"
#   > "$group_all_barcodes"  # Empty file

#   # Loop over directories and append barcode files
#   for dir in $dirs; do
#     barcode_file="${dir}filtered_feature_bc_matrix/barcodes.tsv.gz"
#     if [[ -f "$barcode_file" ]]; then
#       sample_temp="$temp_dir/sample_barcodes.tsv"
#       dirname=$(basename "$dir")
#       zcat "$barcode_file" | awk -v suffix="_${dirname#/}-cellRanger" '{print $0 suffix}' > "$sample_temp"

#       # Count duplicates within this barcode file
#       dup_count=$(count_duplicates "$sample_temp")
#       echo "  🔸 $barcode_file: $dup_count duplicate(s) within file"

#       cat "$sample_temp" >> "$group_all_barcodes"
#     else
#       echo "  ⚠️ Warning: File not found - $barcode_file"
#     fi
#   done

#   # Count duplicates across all samples before merging
#   dup_total=$(count_duplicates "$group_all_barcodes")
#   echo "  ✅ Total duplicates across samples in group '$group_name': $dup_total"

#   # Save merged barcode file (unmodified)
#   cp "$group_all_barcodes" "$merged_file"
#   echo "  📦 Merged barcodes saved to: $merged_file"
#   rm -r "$temp_dir"
# }

# # Loop through all group names
# for group in $(yq eval '.GROUP_DIR | keys | .[]' "$CONFIG_FILE"); do
#   merge_barcodes "$group"
# done


################### count cells for each group/condition ###############
CONFIG_FILE="configs/config.yaml"
# Function to count duplicates in a list
count_file() {
  file=$1
  if [[ "$file" == *.gz ]]; then
    # Handle gzipped files
    total=$(zcat "$file" | wc -l)
  else
    # Handle regular files
    total=$(wc -l < "$file")
  fi
  echo "$total"
}

# Function to merge barcodes
count_barcodes() {
  group_name=$1
  echo "🔹 Processing group: $group_name"

  # Get all directory paths for this group
  dirs=$(yq eval ".GROUP_DIR.${group_name}[]" "$CONFIG_FILE")

  # Loop over directories and append barcode files
  for dir in $dirs; do
    barcode_file="${dir}filtered_feature_bc_matrix/barcodes.tsv.gz"
    if [[ -f "$barcode_file" ]]; then
      # Count duplicates within this barcode file
      bc_count=$(count_file "$barcode_file")
      echo "  🔸 $barcode_file: $bc_count barcodes within file"
    else
      echo "  ⚠️ Warning: File not found - $barcode_file"
    fi
  done
}

# Loop through all group names
for group in $(yq eval '.GROUP_DIR | keys | .[]' "$CONFIG_FILE"); do
  count_barcodes "$group"
done