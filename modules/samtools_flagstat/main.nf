#!/usr/bin/env nextflow

nextflow.enable.types = true

record BamRec {
    name: String
    bam: Path
}

process SAMTOOLS_FLAGSTAT {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/samtools:latest'

    input:
    aln: BamRec

    output:
    record(
        name: aln.name,
        flagstat: file("${aln.name}_flagstat.txt")
    )

    script:
    """
    samtools flagstat ${aln.bam} > ${aln.name}_flagstat.txt
    """

    stub:
    """
    touch ${aln.name}_flagstat.txt
    """
}