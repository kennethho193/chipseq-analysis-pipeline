include { FASTQC } from './modules/fastqc'

workflow {

    samples_ch = channel.fromPath(params.subsampled_samplesheet)
        .flatMap { csv -> csv.splitCsv(header: true) }
        .map { row -> record(name: row.name, fastq: file(row.path)) }

    fastqc_ch = FASTQC(samples_ch)
    fastqc_ch.view()
}