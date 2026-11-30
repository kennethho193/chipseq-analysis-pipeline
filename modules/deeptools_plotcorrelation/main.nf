#!/usr/bin/env nextflow

nextflow.enable.types = true

process PLOTCORRELATION {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/deeptools:latest'

    input:
    matrix: Path
    corrtype: String

    output:
    file("correlation_plot.png")

    script:
    """
    plotCorrelation \\
        -in ${matrix} \\
        -c ${corrtype} \\
        -p heatmap \\
        --plotNumbers \\
        -o correlation_plot.png
    """

    stub:
    """
    touch correlation_plot.png
    """
}