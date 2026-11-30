include { FASTQC } from './modules/fastqc'
include { TRIM } from './modules/trimmomatic'

workflow {

    samples_ch = channel.fromPath(params.subsampled_samplesheet)
        .flatMap { csv -> csv.splitCsv(header: true) }
        .map { row -> record(name: row.name, fastq: file(row.path)) }

    fastqc_ch = FASTQC(samples_ch)
    trim_ch = TRIM(samples_ch, file(params.adapter_fa))
    fastqc_ch.view()
}