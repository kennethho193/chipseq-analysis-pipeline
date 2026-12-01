#!/usr/bin/env nextflow

nextflow.enable.types = true

record MatrixRec {
    name: String
    matrix: Path
}

process PLOTPROFILE {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/deeptools:latest'

    input:
    mat: MatrixRec

    output:
    record(
        name: mat.name,
        png: file("${mat.name}_signal_coverage.png")
    )

    script:
    """
    plotProfile -m ${mat.matrix} -o ${mat.name}_signal_coverage.png
    """

    stub:
    """
    touch ${mat.name}_signal_coverage.png
    """
}