#!/usr/bin/env nextflow

nextflow.enable.types = true

record BamRec {
    name: String
    bam: Path
}

process SAMTOOLS_SORT {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/samtools:latest'

    input:
    aln: BamRec

    output:
    record(
        name: aln.name,
        bam: file("${aln.name}.sorted.bam")
    )

    script:
    """
    samtools sort -@ ${task.cpus} -o ${aln.name}.sorted.bam ${aln.bam}
    """

    stub:
    """
    touch ${aln.name}.sorted.bam
    """
}