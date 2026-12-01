#!/usr/bin/env nextflow

nextflow.enable.types = true

process BEDTOOLS_INTERSECT {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/bedtools:latest'

    input:
    rep1_bed: Path
    rep2_bed: Path

    output:
    file("repr_peaks.bed")

    script:
    """
    bedtools intersect -a ${rep1_bed} -b ${rep2_bed} -u > repr_peaks.bed
    """

    stub:
    """
    touch repr_peaks.bed
    """
}