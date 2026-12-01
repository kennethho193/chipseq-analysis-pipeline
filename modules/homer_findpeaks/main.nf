#!/usr/bin/env nextflow

nextflow.enable.types = true

record PairRec {
    rep: String
    ip: Path
    control: Path
}

process FINDPEAKS {
    label 'process_single'
    container 'ghcr.io/bu-cds-bf528/homer_samtools:latest'

    input:
    pair: PairRec

    output:
    record(
        rep: pair.rep,
        peaks: file("${pair.rep}_peaks.txt")
    )

    script:
    """
    findPeaks ${pair.ip} -style factor -o ${pair.rep}_peaks.txt -i ${pair.control}
    """

    stub:
    """
    touch ${pair.rep}_peaks.txt
    """
}