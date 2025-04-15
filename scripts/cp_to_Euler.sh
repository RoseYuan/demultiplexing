#!/bin/bash

# Usage: ./copy_with_exclusions.sh /source/path /destination/path

# Set source and destination directories
SOURCE_DIR="$1"
DEST_DIR="$2"

# Make sure both parameters are provided
if [ -z "$SOURCE_DIR" ] || [ -z "$DEST_DIR" ]; then
  echo "Usage: $0 /source/path /destination/path"
  exit 1
fi

# Define exclusions - modify these patterns as needed
EXCLUDES=(
  "demultiplexed_res/*"
  "benchmark_res/*"
  "benchmarks/*"
  "logs/*"
  "plink/"
  "plots/"
)

# Build the rsync exclude options
EXCLUDE_PARAMS=()
for pattern in "${EXCLUDES[@]}"; do
  EXCLUDE_PARAMS+=(--exclude="$pattern")
done

# Perform the copy using rsync
rsync -rlt --no-o --no-g "${EXCLUDE_PARAMS[@]}" "$SOURCE_DIR/" "$DEST_DIR/"

echo "Copy completed from $SOURCE_DIR to $DEST_DIR with exclusions."