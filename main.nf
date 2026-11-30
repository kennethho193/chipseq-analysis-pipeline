include { FASTQC } from './modules/fastqc'
include { TRIM } from './modules/trimmomatic'
include { BOWTIE2_BUILD } from './modules/bowtie2_build'
include { BOWTIE2_ALIGN } from './modules/bowtie2_align'

workflow {

    samples_ch = channel.fromPath(params.subsampled_samplesheet)
        .flatMap { csv -> csv.splitCsv(header: true) }
        .map { row -> record(name: row.name, fastq: file(row.path)) }

    fastqc_ch = FASTQC(samples_ch)
    fastqc_ch.view()
    trim_ch = TRIM(samples_ch, file(params.adapter_fa))
    index_ch = BOWTIE2_BUILD(file(params.genome))
    bam_ch = BOWTIE2_ALIGN(trim_ch, index_ch)
}