# Demultiplexing: pipeline and benchmark guide

This folder contains the demultiplexing workflows used to compare methods on the Human_AT Karolinska cohort. It can also be used to demultiplex another dataset from prepared BAMs and donor-genotype VCFs.


## Which workflow should I use?

For a simple starting point, run **Vireo and souporcell without reference genotypes during clustering**, then match their inferred donor clusters to your measured donor genotypes using Demuxafy. These are the `demuxafy_vireo` and `demuxafy_souporcell` workflows. Start with non-imputed donor genotypes (`imputed: 0`).

```text
Prepared BAM + barcodes
          |
          +-- cellSNP → Vireo ----+   
          |                      +→ match clusters to donor VCF → patient IDs
          +-- souporcell --------+
```

This is a starting configuration, not a demonstrated universal winner. The existing analyses describe excessive doublet calls with demuxlet and problems with imputed genotypes in these data; they do not establish a single best method for every dataset.

| Configuration flag | What it runs |
| --- | --- |
| `demuxafy_vireo` | Population-SNP pileup → Vireo → donor matching with `Assign_Indiv_by_Geno.R` |
| `demuxafy_souporcell` | Souporcell → donor matching with `Assign_Indiv_by_Geno.R` |
| `vireo` | Vireo using the donor VCF during inference (`vireo_gt`) |
| `souporcell` | Souporcell using known donor genotypes (`souporcell_gt`) |
| `demuxlet` | Genotype-guided demuxlet; currently the pool-specific VCF branch |

The flags `vireo` and `demuxafy_vireo` select different workflows; the same distinction applies to souporcell.

## 1. Prepare inputs and software

For each pool, provide:

- A coordinate-sorted, indexed BAM named `<pool>.bam` and its index in `BAM_DIR`.
- A gzipped barcode list named `<pool>_barcodes.tsv.gz` in the same directory. Barcodes must match the BAM's `CB` tags; the Vireo pileup uses `UB` for UMIs.
- A bgzip-compressed, indexed donor VCF containing the donors expected in that pool. Keep a mapping from VCF sample IDs to patient IDs.
- The expected number of genetically distinct donors in the pool.

Also provide the matching genome FASTA (`REF_FASTA`, with its index) and population SNP VCF (`POP_VCF`, bgzip-compressed and indexed). The BAM, FASTA, and VCFs must use the same genome build and compatible chromosome names. VCF preparation and liftover are upstream steps, not part of this entry point.

Use Snakemake with Singularity support and provide the container images referenced by the rules:

```text
containers/Demuxafy.sif
containers/souporcell_release.sif
```

Container images and sequencing inputs are not included in Git. See the repository's `notes.md` for the original setup. Record the Snakemake version and container versions/checksums used for your run. The commands below use the existing workflow's `--use-singularity` interface.

**If combining libraries:** barcode sequences can repeat across libraries. Make BAM barcode tags and the barcode list unique before running. The original analysis ultimately used Falko's merged BAMs with library-aware `CB` tags. Simply merging BAMs is insufficient, and the existing merging helper copies barcodes from only the first input library.

## 2. Configure your run

Copy the existing configuration rather than changing the historical benchmark setup:

```bash
cp configs/benchmark.yaml configs/my_run.yaml
```

Edit these entries, retaining the other configuration keys:

| Entry | Set to |
| --- | --- |
| `BAM_DIR` | Directory containing prepared BAMs and barcode lists |
| `OUT_DIR` | A new output directory for this run |
| `REF_FASTA` | Matching reference FASTA |
| `POP_VCF` | Population SNP VCF for Vireo pileup |
| `VCF_FILE.raw` | One non-imputed donor VCF path per pool |
| `GROUP_DIR` | Your pool names; with this direct entry point, values may be empty lists, e.g. `pool1: []` |
| `NUM_CLUSTERS` | Expected donor count per pool, as a list, e.g. `pool1: [8]` |
| `imputed` | `0` for the initial run |

Use identical pool names in `GROUP_DIR`, `NUM_CLUSTERS`, and `VCF_FILE.raw`. Remove the example cohort names and paths. For the two-workflow starting configuration, set:

```yaml
METHODS:
  demuxlet: false
  vireo: false
  souporcell: false
  demuxafy_vireo: true
  demuxafy_souporcell: true
```

## 3. Run demultiplexing

First inspect the planned jobs:

```bash
snakemake --snakefile scripts/demultiplexing/Snakefile \
  --configfile configs/my_run.yaml \
  --cores 10 --use-singularity --dry-run demultiplexing
```

Then run:

```bash
snakemake --snakefile scripts/demultiplexing/Snakefile \
  --configfile configs/my_run.yaml \
  --cores 10 --use-singularity demultiplexing
```

This entry point includes only the demultiplexing rules and requires prepared inputs. It avoids the repository-root Snakefile, which also includes merging and selects the historical benchmark configuration.

Ensure your input/output locations are accessible inside the containers; add site-specific bind mounts if needed. The existing `profiles/slurm/config.yaml` contains personal reference paths and must be adapted before reuse. Its name alone does not configure a cluster executor; the original notes also show running Snakemake inside an `sbatch` allocation.

## 4. Read and check the results

Paths below are relative to `OUT_DIR`; `<k>` is the donor count:

| Output | Meaning |
| --- | --- |
| `vireo/<pool>/k<k>/donor_ids.tsv` | Vireo cell-level assignments and doublet/unassigned calls |
| `demuxafy_vireo/<pool>/k<k>/imputed0/Genotype_ID_key.txt` | Vireo cluster-to-donor mapping |
| `souporcell/<pool>/k<k>/clusters.tsv` | Souporcell cell-level assignments and status |
| `demuxafy_souporcell/<pool>/k<k>/imputed0/Genotype_ID_key.txt` | Souporcell cluster-to-donor mapping |
| `logs/` and `benchmarks/` | Execution logs and resource-use records |

Cluster labels are not patient IDs. Use the matching files to translate singlet clusters to donor IDs, then your sample sheet to translate donor IDs to patient IDs. Retain doublet, unassigned, and unmatched-cluster labels rather than assigning those cells to a patient by force.

Before downstream analysis, inspect donor-matching correlations, cells per donor, doublet/unassigned fractions, and agreement between methods after matching donor identities. Agreement is supporting evidence, not ground truth. Do not select a method simply because it retains more singlets. Genetic demultiplexing also does not resolve same-donor doublets, so expression-based doublet QC remains a separate step.

## Using this repository as benchmark code

The repository preserves several comparisons: demuxlet versus Vireo versus souporcell, genotype-guided versus genotype-free inference, non-imputed versus imputed donor references, and alternative donor counts.

- Enable the appropriate `METHODS` flags to select branches.
- To test imputation, populate `VCF_FILE.imputed` and use `imputed: 1`. For genotype-free branches, this changes the reference used for donor matching, not the clustering itself.
- `NUM_CLUSTERS` can contain multiple values for Vireo and souporcell, for example `[8, 10]`. This does not change the demuxlet donor reference.
- Use separate configurations and output directories when changing inputs or parameters. Keep the same cells and comparable inputs when interpreting differences between methods.
- The demuxlet file also contains a merged-reference rule, but the current `run_demuxlet` target selects only pool-specific VCFs.

Reuse the existing analyses in `scripts/`:

| File | Purpose |
| --- | --- |
| `analysis_demuxlet.qmd` | Demuxlet results and observations |
| `analysis_vireo.qmd` | Vireo assignments and genotype matching |
| `analysis_souporcell.qmd` | Souporcell assignments, ambient RNA, and genotype matching |
| `analysis_all.qmd` | Combined comparisons and expression-based doublet comparisons |

These notebooks are **cohort-specific analysis code**, not an automatic report for arbitrary inputs. Update `proj_folder`, result paths, pool names, donor counts, and sample-sheet mappings, and keep only sections corresponding to the methods you ran. The existing HTML files preserve the rendered analyses; regenerating them requires the original data/results, R packages, and Quarto environment.
