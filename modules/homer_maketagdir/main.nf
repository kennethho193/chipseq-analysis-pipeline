#!/usr/bin/env nextflow

nextflow.enable.types = true

record BamRec {
    name: String
    bam: Path
}

process TAGDIR {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/homer_samtools:latest'

    input:
    aln: BamRec

    output:
    record(
        name: aln.name,
        tagdir: file("${aln.name}_tags")
    )

    script:
    """
    makeTagDirectory ${aln.name}_tags ${aln.bam}
    """

    stub:
    """
    mkdir ${aln.name}_tags
    """
}