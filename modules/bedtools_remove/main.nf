#!/usr/bin/env nextflow

nextflow.enable.types = true

process BEDTOOLS_REMOVE {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/bedtools:latest'

    input:
    peaks: Path
    blacklist: Path

    output:
    file("repr_peaks_filtered.bed")

    script:
    """
    bedtools intersect -a ${peaks} -b ${blacklist} -v > repr_peaks_filtered.bed
    """

    stub:
    """
    touch repr_peaks_filtered.bed
    """
}