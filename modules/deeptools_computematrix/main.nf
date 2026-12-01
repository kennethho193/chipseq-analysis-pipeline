#!/usr/bin/env nextflow

nextflow.enable.types = true

record BwRec {
    name: String
    bw: Path
}

process COMPUTEMATRIX {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/deeptools:latest'

    input:
    sample: BwRec
    genes: Path
    window: Integer

    output:
    record(
        name: sample.name,
        matrix: file("${sample.name}_matrix.gz")
    )

    script:
    """
    computeMatrix scale-regions \\
        -S ${sample.bw} \\
        -R ${genes} \\
        -b ${window} -a ${window} \\
        -p ${task.cpus} \\
        -o ${sample.name}_matrix.gz
    """

    stub:
    """
    touch ${sample.name}_matrix.gz
    """
}