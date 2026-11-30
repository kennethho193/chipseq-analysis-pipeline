#!/usr/bin/env nextflow

nextflow.enable.types = true

record FastqRec {
    name: String
    fastq: Path
}

process FASTQC {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/fastqc:latest'

    input:
    reads: FastqRec

    output:
    record(
        name: reads.name,
        zip: file("${reads.name}_fastqc.zip"),
        html: file("${reads.name}_fastqc.html")
    )

    script:
    """
    ln -s ${reads.fastq} ${reads.name}.fq.gz
    fastqc -t $task.cpus $reads.fastq${reads.name}.fq.gz
    """

    stub:
    """
    touch ${reads.name}_fastqc.zip
    touch ${reads.name}_fastqc.html
    """
}