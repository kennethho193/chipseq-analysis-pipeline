
# Provided Diagram

```mermaid
flowchart TD
    samples[/"samplesheet.csv<br>IP & INPUT, rep1 & rep2"/]
    genome[/"params.genome<br>hg38 FASTA"/]
    gtf[/"params.gtf"/]
    blacklist[/"params.blacklist<br>ENCODE blacklist BED"/]
    genebed[/"UCSC hg38 gene BED"/]

    FASTQC["FASTQC"]
    TRIM["TRIMMOMATIC"]
    BUILD["BOWTIE2_BUILD"]
    ALIGN["BOWTIE2_ALIGN"]
    SORT["SAMTOOLS_SORT"]
    INDEX["SAMTOOLS_INDEX"]
    FLAGSTAT["SAMTOOLS_FLAGSTAT"]
    MULTIQC["MULTIQC"]
    BAMCOV["BAMCOVERAGE"]
    MBWS["MULTIBWSUMMARY"]
    PLOTCOR["PLOTCORRELATION"]
    CMATRIX["COMPUTEMATRIX"]
    PROFILE["PLOTPROFILE"]
    TAGDIR["MAKETAGDIR"]
    PEAKS["FINDPEAKS"]
    POS2BED["POS2BED"]
    INTERSECT["BEDTOOLS_INTERSECT"]
    FILTER["BEDTOOLS_REMOVE_BLACKLIST"]
    ANNOTATE["ANNOTATEPEAKS"]
    MOTIFS["FINDMOTIFSGENOME"]

    samples --> FASTQC
    samples --> TRIM
    genome --> BUILD
    TRIM -- trimmed reads --> ALIGN
    BUILD -- index --> ALIGN
    ALIGN -- BAM --> SORT
    SORT --> INDEX
    SORT --> FLAGSTAT
    FASTQC -- zip --> MULTIQC
    TRIM -- log --> MULTIQC
    FLAGSTAT --> MULTIQC
    INDEX -- sorted BAM + BAI --> BAMCOV
    BAMCOV -- all bigWigs --> MBWS
    MBWS --> PLOTCOR
    BAMCOV -- IP bigWigs only --> CMATRIX
    genebed --> CMATRIX
    CMATRIX --> PROFILE
    SORT --> TAGDIR
    TAGDIR -- IP + INPUT per replicate --> PEAKS
    PEAKS --> POS2BED
    POS2BED -- rep1 + rep2 BEDs --> INTERSECT
    INTERSECT --> FILTER
    blacklist --> FILTER
    FILTER --> ANNOTATE
    FILTER --> MOTIFS
    genome --> ANNOTATE
    gtf --> ANNOTATE
    genome --> MOTIFS
```


# Objective

This Nextflow pipeline processes single-end ChIP-seq data from a human cell line (one transcription factor IP and a matched INPUT control, each in two replicates) to identify reproducible binding sites and characterize them. Raw reads are quality-checked with FastQC, adapter- and quality-trimmed with Trimmomatic, and aligned to the GRCh38 primary assembly with Bowtie2. Alignments are sorted, indexed, and summarized with Samtools, and read- and alignment-level QC is aggregated into a single MultiQC report. Each sample is converted into a bigWig coverage track with deepTools, which feeds sample-level QC (genome-wide correlation and fingerprint plots) and, for IP samples only, a signal profile across gene bodies (computeMatrix + plotProfile). For peak calling, HOMER tag directories are built per sample and peaks are called separately for each replicate using that replicate's IP against its matched INPUT. The two replicate peak sets are intersected with bedtools to obtain reproducible peaks, which are then filtered against the ENCODE hg38 blacklist. The final peak set is annotated to genomic features with HOMER annotatePeaks (GENCODE v45 GTF) and scanned for enriched sequence motifs with HOMER findMotifsGenome.

# Inputs

1. **4 samples**: IP_rep1, IP_rep2, INPUT_rep1, INPUT_rep2. Single-end reads, one gzipped FASTQ per sample.
2. Samples are recorded in a CSV samplesheet with columns **`name`** (sample ID) and **`path`** (absolute path to the FASTQ.gz). Two samplesheets exist:
   - `params.subsampled_samplesheet` → `subsampled_samplesheet.csv` (development; names carry a `_subset` suffix, e.g. `IP_rep1_subset`)
   - `params.samplesheet` → `full_samplesheet.csv` (final run, executed once)
3. Sample role and replicate are parsed from `name`: the condition is the text before the first underscore (`IP` / `INPUT`) and the replicate is the `rep[0-9]+` match. This works for both samplesheets despite the `_subset` suffix.
4. Reference files (from `nextflow.config`):
   - `params.genome`: GRCh38 primary assembly FASTA (GENCODE)
   - `params.gtf`: GENCODE v45 primary assembly annotation GTF
   - `params.adapter_fa`: TruSeq3-SE adapter FASTA (Trimmomatic)
   - `params.blacklist`: ENCODE hg38 blacklist v2 BED
   - `params.ucsc_genes`: UCSC Table Browser hg38 gene BED (TSS–TES, whole genome)

# Outputs

Per Sample (×4):

- `${sample_id}_fastqc.zip`, `${sample_id}_fastqc.html`
- `${sample_id}_trimmed.fastq.gz`, `${sample_id}_trim.log`
- `${sample_id}.bam` → `${sample_id}.sorted.bam` + `${sample_id}.sorted.bam.bai`
- `${sample_id}_flagstat.txt`
- `${sample_id}.bw` (bigWig coverage track)
- `${sample_id}_fingerprint.png`
- `${sample_id}_tags/` (HOMER tag directory)

Per Replicate (×2, IP + INPUT pair):

- `${rep}_peaks.txt` (HOMER findPeaks)
- `${rep}_peaks.bed` (pos2bed)

Per IP sample (×2):

- `${sample_id}_matrix.gz` (computeMatrix)
- `${sample_id}_signal_coverage.png` (plotProfile)

Per pipeline run (×1):

- `bowtie2_index/`
- `multiqc_report.html`
- `bw_all.npz` (multiBigwigSummary)
- `correlation_plot.png`
- `repr_peaks.bed` (reproducible peaks)
- `repr_peaks_filtered.bed` (blacklist-filtered reproducible peaks)
- `annotated_peaks.txt`
- `motifs/` (HOMER findMotifsGenome results, incl. `knownResults.txt`)

# Pipeline Steps

## Pipeline Table

| Step | Input type | Depends on |
|---|---|---|
| FASTQC *(sample)* | FASTQ.gz | samplesheet |
| TRIM *(sample)* | FASTQ.gz + adapter FASTA | samplesheet, `params.adapter_fa` |
| BOWTIE2_BUILD *(once)* | Genome FASTA | `params.genome` |
| BOWTIE2_ALIGN *(sample)* | Trimmed FASTQ.gz + index directory | TRIM, BOWTIE2_BUILD |
| SAMTOOLS_SORT *(sample)* | BAM | BOWTIE2_ALIGN |
| SAMTOOLS_IDX *(sample)* | Sorted BAM | SAMTOOLS_SORT |
| SAMTOOLS_FLAGSTAT *(sample)* | Sorted BAM | SAMTOOLS_SORT |
| MULTIQC *(once)* | FastQC zips + Trimmomatic logs + flagstat TXTs (collected) | FASTQC, TRIM, SAMTOOLS_FLAGSTAT |
| BAMCOVERAGE *(sample)* | Sorted BAM + BAI | SAMTOOLS_IDX |
| MULTIBWSUMMARY *(once)* | All bigWigs (collected) | BAMCOVERAGE |
| PLOTCORRELATION *(once)* | `.npz` matrix | MULTIBWSUMMARY |
| PLOTFINGERPRINT *(sample)* | Sorted BAM + BAI | SAMTOOLS_IDX |
| TAGDIR *(sample)* | Sorted BAM | SAMTOOLS_SORT |
| FINDPEAKS *(replicate)* | IP tag dir + INPUT tag dir (joined on rep) | TAGDIR |
| POS2BED *(replicate)* | HOMER peaks TXT | FINDPEAKS |
| BEDTOOLS_INTERSECT *(once)* | rep1 BED + rep2 BED | POS2BED |
| BEDTOOLS_REMOVE *(once)* | Reproducible peaks BED + blacklist BED | BEDTOOLS_INTERSECT, `params.blacklist` |
| ANNOTATE *(once)* | Filtered peaks BED + genome FASTA + GTF | BEDTOOLS_REMOVE, `params.genome`, `params.gtf` |
| FIND_MOTIFS_GENOME *(once)* | Filtered peaks BED + genome FASTA | BEDTOOLS_REMOVE, `params.genome` |
| COMPUTEMATRIX *(IP sample)* | IP bigWig + gene BED | BAMCOVERAGE (filtered to IP), `params.ucsc_genes` |
| PLOTPROFILE *(IP sample)* | `matrix.gz` | COMPUTEMATRIX |

# Development Workflow

Every process defines a `stub:` run that produces placeholder output files. All of
the stub runs should use the name from the CSV to identify outputs by their name.

1. Validate channel logic with `nextflow run main.nf -stub-run` (directory outputs created with `mkdir`, files with `touch`).
2. Run end-to-end on `subsampled_samplesheet.csv` with `-profile singularity,cluster` (peak calling is not expected to give meaningful results on subsampled data).
3. Switch the initial channel to `params.samplesheet` and run the full data **once**.
4. After success, delete `work/` and any large intermediates in `results/`.

# Environment and Reproducibility
For this project, we are switching over to using Docker containers through Singularity.

| Tool | Env file | Version |
|---|---|---|
| FastQC | `containers/fastqc/fastqc_env.yml` | 0.12.1 |
| Trimmomatic | `containers/trimmomatic/trimmomatic_env.yml` | 0.40 |
| Bowtie2 (+ Samtools 1.23) | `containers/bowtie2/bowtie2_env.yml` | 2.5.5 |
| Samtools | `containers/samtools/samtools_env.yml` | 1.23 |
| MultiQC | `containers/multiqc/multiqc_env.yml` | 1.33 |
| deepTools | `containers/deeptools/deeptools_env.yml` | 3.5.6 |
| HOMER (+ Samtools 1.23) | `containers/homer/homer_env.yml` | 5.1 |
| Bedtools | `containers/bedtools/bedtools_env.yml` | 2.31.1 |


# Resource Requirements

| CPUs | RAM | Label | Rationale |
|---|---|---|---|
| 1 | ~1 slot of memory | `process_single` | Single-threaded or lightweight steps: FASTQC (one file per sample), SAMTOOLS_IDX, SAMTOOLS_FLAGSTAT, MULTIQC, PLOTCORRELATION, PLOTPROFILE, TAGDIR, FINDPEAKS, POS2BED, BEDTOOLS_INTERSECT, BEDTOOLS_REMOVE, ANNOTATE |
| 4 | ~4 slots of memory | `process_low` | Multithreaded but moderate: TRIM (`-threads`), SAMTOOLS_SORT (`-@`), BAMCOVERAGE / MULTIBWSUMMARY / PLOTFINGERPRINT / COMPUTEMATRIX (`-p`) |
| 8 | ~8 slots of memory | `process_medium` | Heavy per-sample work: BOWTIE2_ALIGN (`-p`) on full-depth reads; FIND_MOTIFS_GENOME (`-p`, genome-wide background sequence extraction) |
| 16 | ~16 slots of memory | `process_high` | BOWTIE2_BUILD on the full ~3.1 Gb hg38 genome: the most CPU- and memory-intensive step, run once (`--threads`) |

# Success Criteria

The stub-run correctly produces named placeholder outputs for each row in the original CSV.

The full run completes and publishes to `results/`: MultiQC report, correlation plot, fingerprint plots, bigWigs for every sample, per-replicate findPeaks results, the reproducible blacklist-filtered peak BED, annotated peaks, motif results, and the IP signal profile plots.

# Out of Scope

- PCR duplicate marking/removal and mapping-quality filtering of BAMs (not requested; duplication is assessed in QC only)
- Alternative peak callers (e.g., MACS3) or IDR-based reproducibility
- Differential binding between conditions (design has a single condition)
- Gene-set / region enrichment (GREAT, DAVID, Enrichr), performed in the Jupyter notebook
- Genome browser visualization and integration with the paper's RNA-seq results (Phase 2, notebook)

# Validation Table

| Step | Parameter justification | Confidence | Validation |
|---|---|---|---|
| Adapter & quality trimming (Trimmomatic) | `SE` mode with `ILLUMINACLIP:TruSeq3-SE.fa:2:30:10 LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36` (Trimmomatic manual recommended settings for single-end TruSeq libraries) | High | Most reads survive trimming (>90%); FastQC adapter content is low; trim log reviewed in MultiQC |
| Alignment (Bowtie2) | Default end-to-end `--sensitive` mode; non-splice-aware aligner appropriate for DNA reads; output piped to `samtools view -b` | High | Overall alignment rate high (>90%) in MultiQC; similar rates across IP and INPUT |
| Alignment QC (samtools flagstat + MultiQC) | Defaults | High | Mapped-read counts and percentages consistent across samples; no sample is an outlier |
| Coverage tracks (deepTools bamCoverage) | Defaults (bin size 50 bp, no normalization); `-p` set to allocated CPUs | Medium | bigWigs load in a genome browser and show IP enrichment at visible peaks vs flat INPUT |
| Sample correlation (multiBigwigSummary + plotCorrelation) | `multiBigwigSummary bins` genome-wide; **Spearman** correlation, because bin counts are dominated by zeros and a few very high bins, and rank-based correlation is robust to those outliers | Medium | IP replicates correlate more with each other than with INPUTs; INPUTs cluster together |
| Peak calling (HOMER findPeaks) | `-style factor` (transcription-factor-style narrow peaks) with `-i` matched INPUT tag directory per replicate; other parameters default | Medium | Thousands of peaks per replicate on full data; fingerprint shows IP separation from INPUT; top motif matches a plausible TF |
| Reproducible peaks (bedtools intersect) | `bedtools intersect -a rep1 -b rep2 -u`: keep rep1 peaks overlapping ≥1 bp of any rep2 peak, keeping the full peak interval (not trimmed to the overlap) for downstream annotation/motif search | Medium | Reproducible set is a substantial fraction of the smaller replicate set; compare with the reverse direction (rep2 vs rep1) |
| Blacklist filtering (bedtools intersect -v) | `bedtools intersect -v -a repr_peaks.bed -b hg38-blacklist.v2.bed`: removes any peak overlapping a blacklist region by ≥1 bp | High | Filtered count ≤ reproducible count; zero overlap when re-intersecting output with the blacklist |
| Peak annotation (HOMER annotatePeaks) | `annotatePeaks.pl <peaks.bed> <genome.fa> -gtf <gencode.gtf>` for custom-genome annotation matching the alignment reference | High | Every peak annotated; promoter-TSS fraction enriched over genome background |
| Motif finding (HOMER findMotifsGenome) | `findMotifsGenome.pl <peaks.bed> <genome.fa> motifs/ -size 200` (default size, centered on peak); `-p` set to allocated CPUs | Medium | Top known motif is highly significant and present in a large % of targets vs background |
