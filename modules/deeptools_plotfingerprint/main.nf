#!/usr/bin/env nextflow

nextflow.enable.types = true

record BamIdxRec {
    name: String
    bam: Path
    bai: Path
}

process PLOTFINGERPRINT {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/deeptools:latest'

    input:
    aln: BamIdxRec

    output:
    record(
        name: aln.name,
        png: file("${aln.name}_fingerprint.png")
    )

    script:
    """
    plotFingerprint \\
        -b ${aln.bam} \\
        --labels ${aln.name} \\
        --skipZeros \\
        -p ${task.cpus} \\
        --plotFile ${aln.name}_fingerprint.png
    """

    stub:
    """
    touch ${aln.name}_fingerprint.png
    """
}