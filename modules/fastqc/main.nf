#!/usr/bin/env nextflow

nextflow.enable.types = true

process FASTQC {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/fastqc:latest'

    input:
    record(
        name: String,
        fastq: Path
    )

    output:
    record(
        name: name,
        zip: file("${name}_fastqc.zip"),
        html: file("${name}_fastqc.html")
    )

    script:
    """
    ln -s ${fastq} ${name}.fq.gz
    fastqc -t ${task.cpus} ${name}.fq.gz
    """

    stub:
    """
    touch ${name}_fastqc.zip
    touch ${name}_fastqc.html
    """
}