#!/usr/bin/env nextflow

nextflow.enable.types = true

record BamIdxRec {
    name: String
    bam: Path
    bai: Path
}

process BAMCOVERAGE {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/deeptools:latest'

    input:
    aln: BamIdxRec

    output:
    record(
        name: aln.name,
        bw: file("${aln.name}.bw")
    )

    script:
    """
    bamCoverage -b ${aln.bam} -o ${aln.name}.bw -p ${task.cpus}
    """

    stub:
    """
    touch ${aln.name}.bw
    """
}