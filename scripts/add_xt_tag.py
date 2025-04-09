import pysam
import sys
import os
import glob

# Optional: get BAM files from command line or current dir
bam_files = sys.argv[1:] if len(sys.argv) > 1 else glob.glob("*.bam")

for bam_file in bam_files:
    print(f"Processing {bam_file}...")

    # Create temp output file
    temp_file = bam_file + ".tmp.bam"

    in_bam = pysam.AlignmentFile(bam_file, "rb", threads=10)
    out_bam = pysam.AlignmentFile(temp_file, "wb", template=in_bam, threads=10)

    for read in in_bam:
        # Get CB tag (cell barcode)
        try:
            cb = read.get_tag("CB")
        except KeyError:
            cb = None

        # Get RG tag and extract the prefix
        try:
            rg = read.get_tag("RG")
            rg_prefix = rg.split(":")[0]
        except KeyError:
            rg_prefix = None

        # Add new tag if both CB and RG are found
        if cb and rg_prefix:
            combined = f"{cb}_{rg_prefix}"
            read.set_tag("XT", combined, value_type='Z')

        out_bam.write(read)

    in_bam.close()
    out_bam.close()

    # Replace original BAM file with modified one
    os.replace(temp_file, bam_file)

    # Index the updated BAM
    pysam.index(bam_file)

    print(f"Updated {bam_file} ✅")

print("Done!")