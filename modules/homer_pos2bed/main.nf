#!/usr/bin/env nextflow

nextflow.enable.types = true

record PeakRec {
    rep: String
    peaks: Path
}

process POS2BED {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/homer_samtools:latest'

    input:
    peak: PeakRec

    output:
    record(
        rep: peak.rep,
        bed: file("${peak.rep}_peaks.bed")
    )

    script:
    """
    pos2bed.pl ${peak.peaks} > ${peak.rep}_peaks.bed
    """

    stub:
    """
    touch ${peak.rep}_peaks.bed
    """
}