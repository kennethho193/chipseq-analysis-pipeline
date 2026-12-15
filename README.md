# ChIP-seq Analysis Pipeline

A Nextflow pipeline for transcription factor ChIP-seq, from raw single-end reads to reproducible peaks, motifs, and annotated target genes. The pipeline was run blind on an unnamed factor in a human cell line, and the results were then compared with the published study the data came from: a RUNX1 ChIP-seq experiment in MCF-7 breast cancer cells.

Built for BF528 (Genomic Data Analysis) at Boston University and run on the BU Shared Computing Cluster.

## Pipeline

| Step | Tool | Notes |
|------|------|-------|
| Read QC | FastQC v0.12.1 | Run on every sample |
| Trimming | Trimmomatic v0.40 | Adapter clipping and quality trimming |
| Alignment | Bowtie2 v2.5.5 | GRCh38 primary assembly |
| BAM processing | samtools v1.23 | Sort, index, flagstat |
| QC summary | MultiQC v1.33 | FastQC, Trimmomatic, and flagstat reports |
| Coverage and sample QC | deepTools v3.5.6 | bigWigs, Spearman correlation, fingerprint plots, signal profiles |
| Peak calling | HOMER v5.1 | Factor mode, each IP paired with its matched input |
| Reproducible peaks | bedtools v2.31.1 | Overlap between replicates, ENCODE blacklist removed |
| Annotation and motifs | HOMER | annotatePeaks.pl and findMotifsGenome.pl |
| Downstream analysis | Python (pandas, seaborn), DAVID | `chipseq-report.ipynb` |

Every process runs in its own container (Docker images executed with Singularity).

## Results

**Quality control.** All four samples (two IP replicates with matched inputs) aligned at 93.5% to 98.3% after trimming. The IP samples had high duplication (89% and 74%), which the report discusses as the main data quality limitation.

**Peaks.** Replicate peak calls were intersected and blacklist-filtered to give 6,429 reproducible peaks. About 44% fall in promoters, and both replicates show signal centered at transcription start sites.

**Blind identification of the factor.** Before seeing the paper, motif analysis pointed to a RUNX family factor: the top four known motifs were all RUNX variants (p < 1e-236, 3 to 5 fold enriched). Co-enrichment of FOXA1 and GRHL2 motifs suggested an epithelial cell type. The study confirmed the factor as RUNX1 in MCF-7 breast cancer cells.

**Integration with RNA-seq.** Using the authors' RUNX1 knockdown RNA-seq results, about 18% of differentially expressed genes had a reproducible peak within 20 kb of their TSS, close to the roughly 20% reported in the paper.

**Comparison with the paper.** This pipeline called more peaks than the authors, mostly from replicate 1. The report attributes this mainly to keeping duplicate reads in a highly duplicated sample, and outlines how deduplication and stricter reproducibility criteria would test that.


### Figures

![Sample correlation](figures/correlation_plot.png)

*Figure 1. Spearman correlation of read coverage in 10 kb bins across all four samples. The inputs cluster tightly (ρ = 0.86), while the IP replicates correlate only moderately (ρ = 0.63), reflecting weaker enrichment in IP_rep2 and high duplication in IP_rep1.*

<p>
  <img src="figures/IP_rep1_signal_coverage.png" width="49%">
  <img src="figures/IP_rep2_signal_coverage.png" width="49%">
</p>

*Figure 2. Average IP signal across all hg38 genes, scaled from transcription start site (TSS) to end site (TES) with 2 kb flanks, for replicate 1 (left) and replicate 2 (right). Both replicates show a sharp peak at the TSS, about four-fold above background, indicating reproducible promoter binding.*

## Repository layout

```
main.nf                 Workflow definition and input channels
nextflow.config         Paths to reference files and samplesheets, cluster profiles
modules/                One Nextflow process per tool
chipseq-report.ipynb    QC, peaks, motifs, annotation, enrichment, and paper comparison
figures/                Key plots from the report
```

## Running it

Requires Nextflow and Singularity. Raw data and reference files are not included; set their paths in `nextflow.config`.

```bash
# Test the workflow logic with empty placeholder files
nextflow run main.nf -stub

# Full run on an SGE cluster
nextflow run main.nf -profile singularity,cluster -with-report
```

## Reference

Barutcu AR, Hong D, Lajoie BR, et al. RUNX1 contributes to higher-order chromatin organization and gene regulation in breast cancer cells. *Biochimica et Biophysica Acta*. 2016;1859(11):1389-1397. [doi:10.1016/j.bbagrm.2016.08.003](https://doi.org/10.1016/j.bbagrm.2016.08.003)
