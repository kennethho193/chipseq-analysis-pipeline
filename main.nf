include { FASTQC } from './modules/fastqc'
include { TRIM } from './modules/trimmomatic'
include { BOWTIE2_BUILD } from './modules/bowtie2_build'
include { BOWTIE2_ALIGN } from './modules/bowtie2_align'
include { SAMTOOLS_SORT }     from './modules/samtools_sort'
include { SAMTOOLS_IDX }      from './modules/samtools_idx'
include { SAMTOOLS_FLAGSTAT } from './modules/samtools_flagstat'
include { MULTIQC } from './modules/multiqc'
include { BAMCOVERAGE } from './modules/deeptools_bamcoverage'
include { MULTIBWSUMMARY }  from './modules/deeptools_multibwsummary'
include { PLOTCORRELATION } from './modules/deeptools_plotcorrelation'
include { PLOTFINGERPRINT } from './modules/deeptools_plotfingerprint'
include { TAGDIR } from './modules/homer_maketagdir'
include { FINDPEAKS } from './modules/homer_findpeaks'
include { POS2BED } from './modules/homer_pos2bed'
include { BEDTOOLS_INTERSECT } from './modules/bedtools_intersect'
include { BEDTOOLS_REMOVE } from './modules/bedtools_remove'
include { ANNOTATE } from './modules/homer_annotatepeaks'
include { FIND_MOTIFS_GENOME } from './modules/homer_findmotifsgenome'
include { COMPUTEMATRIX } from './modules/deeptools_computematrix'
include { PLOTPROFILE }   from './modules/deeptools_plotprofile'

workflow {
    main:
    samples_ch = channel.fromPath(params.samplesheet)
        .flatMap { csv -> csv.splitCsv(header: true) }
        .map { row -> record(name: row.name, fastq: file(row.path)) }

    //QC, trimming, alignment
    fastqc_ch   = FASTQC(samples_ch)
    trim_ch     = TRIM(samples_ch, file(params.adapter_fa))
    index_ch    = BOWTIE2_BUILD(file(params.genome))
    bam_ch      = BOWTIE2_ALIGN(trim_ch, index_ch)
    sorted_ch   = SAMTOOLS_SORT(bam_ch)
    indexed_ch  = SAMTOOLS_IDX(sorted_ch)
    flagstat_ch = SAMTOOLS_FLAGSTAT(sorted_ch)

    qc_ch = fastqc_ch.map { r -> r.zip }
        .mix(trim_ch.map { r -> r.log })
        .mix(flagstat_ch.map { r -> r.flagstat })
        .collect()
    multiqc_ch = MULTIQC(qc_ch)

    //Coverage and sample QC
    bw_ch          = BAMCOVERAGE(indexed_ch)
    npz_ch         = MULTIBWSUMMARY(bw_ch.map { r -> r.bw }.collect())
    corr_ch        = PLOTCORRELATION(npz_ch, params.corrtype)
    fingerprint_ch = PLOTFINGERPRINT(indexed_ch)

    //Peak calling
    tagdir_ch = TAGDIR(sorted_ch)

    ip_ch = tagdir_ch
        .filter { r -> r.name.startsWith('IP') }
        .map { r -> record(rep: r.name.tokenize('_')[1], ip: r.tagdir) }
    control_ch = tagdir_ch
        .filter { r -> r.name.startsWith('INPUT') }
        .map { r -> record(rep: r.name.tokenize('_')[1], control: r.tagdir) }

    peaks_ch = FINDPEAKS(ip_ch.join(control_ch, by: 'rep'))
    bed_ch   = POS2BED(peaks_ch)

    rep1_bed_ch = bed_ch.filter { r -> r.rep == 'rep1' }.map { r -> r.bed }
    rep2_bed_ch = bed_ch.filter { r -> r.rep == 'rep2' }.map { r -> r.bed }
    repr_ch     = BEDTOOLS_INTERSECT(rep1_bed_ch, rep2_bed_ch)
    filtered_ch = BEDTOOLS_REMOVE(repr_ch, file(params.blacklist))

    //Annotation and motifs
    annot_ch  = ANNOTATE(filtered_ch, file(params.genome), file(params.gtf))
    motifs_ch = FIND_MOTIFS_GENOME(filtered_ch, file(params.genome))

    //Signal profile (IP only)
    ip_bw_ch   = bw_ch.filter { r -> r.name.startsWith('IP') }
    matrix_ch  = COMPUTEMATRIX(ip_bw_ch, file(params.ucsc_genes), params.window)
    profile_ch = PLOTPROFILE(matrix_ch)

    publish:
    multiqc      = multiqc_ch
    correlation  = corr_ch
    fingerprints = fingerprint_ch
    bigwigs      = bw_ch
    rep_peaks    = peaks_ch
    filtered     = filtered_ch
    annotated    = annot_ch
    motifs       = motifs_ch
    profiles     = profile_ch
    repr         = repr_ch
}

output {
    multiqc      { path 'multiqc' }
    correlation  { path 'deeptools' }
    fingerprints { path 'deeptools' }
    bigwigs      { path 'bigwigs' }
    rep_peaks    { path 'peaks' }
    filtered     { path 'peaks' }
    annotated    { path 'homer' }
    motifs       { path 'homer' }
    profiles     { path 'deeptools' }
    repr         { path 'peaks' }
}