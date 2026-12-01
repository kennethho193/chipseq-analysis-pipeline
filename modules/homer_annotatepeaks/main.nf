#!/usr/bin/env nextflow

nextflow.enable.types = true

process ANNOTATE {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/homer_samtools:latest'

    input:
    peaks: Path
    genome: Path
    gtf: Path

    output:
    file("annotated_peaks.txt")

    script:
    """
    annotatePeaks.pl ${peaks} ${genome} -gtf ${gtf} > annotated_peaks.txt
    """

    stub:
    """
    touch annotated_peaks.txt
    """
}