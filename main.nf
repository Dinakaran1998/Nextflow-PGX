#!/usr/bin/env nextflow

/*
 * Pharmacogenomics (PGx) Nextflow pipeline
 * Input: VCF → PGx annotation → Report
 */

params.vcfs   = "s3://aws-batch-input-bioinformatics/pgx.vcf.gz"
params.outdir = "s3://aws-batch-input-bioinformatics/pgx_results/"

process PGX_ANNOTATION {
    tag "${vcf_file.baseName}"
    publishDir "${params.outdir}", mode: 'copy'
    container '<aws_account_id>.dkr.ecr.us-east-1.amazonaws.com/pgx:latest'  // any existing container with Java

    input:
    path vcf_file
    path pharmcat_jar

    output:
    path("*")   // capture everything generated in work dir

    script:
    """
    java -jar $pharmcat_jar \
        matcher --matcher-vcf $vcf_file \
        --out .
    """
}

workflow {
    Channel.fromPath(params.vcfs).set { vcf_ch }
    Channel.fromPath('s3://aws-batch-input-bioinformatics/jar_pharmcat/pharmcat-3.0.1-all.jar').set { pharmcat_ch }

    PGX_ANNOTATION(vcf_ch, pharmcat_ch)
}
