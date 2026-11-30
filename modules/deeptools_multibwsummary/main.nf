#!/usr/bin/env nextflow

nextflow.enable.types = true

process MULTIBWSUMMARY {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/deeptools:latest'

    input:
    bigwigs: List<Path>

    output:
    file("bw_all.npz")

    script:
    """
    multiBigwigSummary bins \\
        -b ${bigwigs.join(' ')} \\
        --smartLabels \\
        -p ${task.cpus} \\
        -o bw_all.npz
    """

    stub:
    """
    touch bw_all.npz
    """
}