#!/usr/bin/env nextflow

nextflow.enable.types = true

record FastqRec {
    name: String
    fastq: Path
}

process TRIM {
    label 'process_low'
    container 'ghcr.io/bu-cds-bf528/trimmomatic:latest'

    input:
    reads: FastqRec
    adapter: Path

    output:
    record(
        name: reads.name,
        fastq: file("${reads.name}_trimmed.fastq.gz"),
        log: file("${reads.name}_trim.log")
    )

    script:
    """
    trimmomatic SE -threads ${task.cpus} \\
        ${reads.fastq} \\
        ${reads.name}_trimmed.fastq.gz \\
        ILLUMINACLIP:${adapter}:2:30:10 LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36 \\
        2> ${reads.name}_trim.log
    """

    stub:
    """
    touch ${reads.name}_trimmed.fastq.gz
    touch ${reads.name}_trim.log
    """
}