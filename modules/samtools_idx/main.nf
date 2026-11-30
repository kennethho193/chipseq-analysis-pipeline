#!/usr/bin/env nextflow

nextflow.enable.types = true

record BamRec {
    name: String
    bam: Path
}

process SAMTOOLS_IDX {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/samtools:latest'

    input:
    aln: BamRec

    output:
    record(
        name: aln.name,
        bam: aln.bam,
        bai: file("${aln.name}.sorted.bam.bai")
    )

    script:
    """
    samtools index ${aln.bam}
    """

    stub:
    """
    touch ${aln.name}.sorted.bam.bai
    """
}