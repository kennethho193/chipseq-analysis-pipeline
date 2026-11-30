#!/usr/bin/env nextflow

nextflow.enable.types = true

record FastqRec {
    name: String
    fastq: Path
}

process BOWTIE2_ALIGN {
    label 'process_medium'
    container 'ghcr.io/bu-cds-bf528/bowtie2:latest'

    input:
    reads: FastqRec
    index: Path

    output:
    record(
        name: reads.name,
        bam: file("${reads.name}.bam")
    )

    script:
    """
    bowtie2 -p ${task.cpus} -x ${index}/genome -U ${reads.fastq} \\
        | samtools view -bS - > ${reads.name}.bam
    """

    stub:
    """
    touch ${reads.name}.bam
    """
}