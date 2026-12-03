params {
	entry_workflow = "TAXONOMIC_CLASSIFICATION"
	reads = "data/*_{R1,R2}.fastq.gz"
	host_depleted_reads = "results/host_depleted/*_host_depleted_R{1,2}.fastq.gz"
	outdir = "results"
	ref_index = "resources/host_index/"
	kraken_db = "resources/kraken_db/"
	eggnog_db = "resources/eggnog_db"
	amrfinder_db = "resources/amrfinder_db/latest"
	}
	
include { FASTQC as FASTQC_RAW; FASTQC as FASTQC_TRIMMED } from './modules/fastqc'
include { MULTIQC as MULTIQC_RAW; MULTIQC as MULTIQC_TRIMMED } from './modules/multiqc'

process TRIMMOMATIC {

	tag "$sample_id"

	container 'phase1:latest'

	cpus 30

	publishDir path: { "${params.outdir}/trimmed" }, mode: 'copy'

	input:
	tuple val(sample_id), path(r1), path(r2)

	output:
	tuple val(sample_id),
	path("${sample_id}_R1_paired.fastq.gz"),
	path("${sample_id}_R2_paired.fastq.gz"),
	emit: paired

	tuple val(sample_id),
	path("${sample_id}_R1_unpaired.fastq.gz"),
	path("${sample_id}_R2_unpaired.fastq.gz"),
	emit: unpaired

	script:
	"""
	java -jar /opt/wrkdir/trimmomatic.jar PE \
        -threads ${task.cpus} \
        -phred33 \
        ${r1} \
        ${r2} \
        ${sample_id}_R1_paired.fastq.gz \
        ${sample_id}_R1_unpaired.fastq.gz \
        ${sample_id}_R2_paired.fastq.gz \
        ${sample_id}_R2_unpaired.fastq.gz \
        ILLUMINACLIP:/opt/wrkdir/adapters/TruSeq3-PE-2-GGGGG.fa:2:30:10:8:true \
        MINLEN:36
	"""
	}

process HOST_DEPLETION {

	tag "$sample_id"

	container 'phase1:latest'

	cpus 30

	publishDir path: {"${params.outdir}/host_depleted"}, mode: 'copy'

	input:
	tuple val(sample_id), path(r1), path(r2)
	path ref_index

	output:
	tuple val(sample_id),
        path("${sample_id}_host_depleted_R1.fastq.gz"),
        path("${sample_id}_host_depleted_R2.fastq.gz"),
        path("${sample_id}_bowtie2.log"),
        emit: host_depleted

	script:

	"""
	set -o pipefail

	bowtie2 \
	-p ${task.cpus} \
	-x ${ref_index}/host_ref \
	-1 ${r1} \
	-2 ${r2} \
	--very-sensitive-local \
	--reorder \
	2> ${sample_id}_bowtie2.log \
	| samtools view -u -f 12 -F 2304 - \
	| samtools collate -u -O - \
	| samtools fastq \
	-1 ${sample_id}_host_depleted_R1.fastq \
	-2 ${sample_id}_host_depleted_R2.fastq \
	-0 /dev/null \
	-s /dev/null \
	-n -   

	gzip -f ${sample_id}_host_depleted_R1.fastq
	gzip -f ${sample_id}_host_depleted_R2.fastq
	"""
	}


process KRAKEN {

	tag "$sample_id : Taxonomic Classification"

	container 'phase2:latest'

	cpus 30

	publishDir path: {"${params.outdir}/result_kraken"}, mode: 'copy'

	input:
	tuple val(sample_id), path(r1), path(r2)
	path kraken_db

	output:
	tuple val(sample_id),
	path("${sample_id}.kraken2.out"),
	path("${sample_id}.report"),
	emit: kraken_results

	script:
	"""
	set -o pipefail
	
	kraken2 \
	--db ${kraken_db} \
	--threads ${task.cpus} \
	--paired \
	--gzip-compressed \
	--report ${sample_id}.report \
	--output ${sample_id}.kraken2.out \
	${r1} \
	${r2}

	"""
	}

process BRACKEN {

	tag "$sample_id : Abundance Estimation"

	container 'phase2:latest'

	publishDir path: {"${params.outdir}/result_bracken"}, mode: 'copy'

	input:
	tuple val(sample_id), path(report)
	path kraken_db

	output:
	tuple val(sample_id),
	path("${sample_id}_abundance.txt"),
	path("${sample_id}_bracken.report"),
	emit: bracken_results

	script:
        """
        set -o pipefail

        bracken \
        -d ${kraken_db} \
	-i ${report} \
	-o ${sample_id}_abundance.txt \
	-w ${sample_id}_bracken.report \
        -r 150 \
	-l S \
	-t 10

        """
        }

process METASPADES {

        tag "$sample_id"

        container 'phase3:latest'

        cpus 30
	memory '128 GB'

	publishDir path: { "${params.outdir}/assembly/${sample_id}" }, mode: 'copy'

        input:
        tuple val(sample_id), path(r1), path(r2)

        output:
	tuple val(sample_id), path("assembly_output/"), emit: assembly_output
	
        script:
        """
        metaspades.py \
		--meta \
		-1 ${r1} \
		-2 ${r2} \
		-t ${task.cpus} \
		-m 128 \
		-o assembly_output
        """
        }

process SEQKIT {
	
	tag "$sample_id"

	container 'phase3:latest'

	publishDir "${params.outdir}/assembly/qc", mode: 'copy'

	input:
        tuple val(sample_id), path(assembly_dir)

        output:
        tuple val(sample_id), path("${sample_id}.txt"), emit: assembly_qc

	script:
	"""
	seqkit stats \
	-a \
	-T \
	"${assembly_dir}/contigs.fasta" \
	> "${sample_id}.txt"
	"""
	}

process PRODIGAL {

	tag "$sample_id"

	container 'phase3:latest'

	publishDir "${params.outdir}/prodigal_results", mode: 'copy'

	input:
	tuple val(sample_id), path(assembly_dir)

	output:
	tuple val(sample_id), 
	path("${sample_id}.genes.gff"),
	path("${sample_id}.proteins.faa"),
	path("${sample_id}.cds.fna"),
	emit: prodigal_res

	script:
	"""
	prodigal \
		-i "${assembly_dir}/contigs.fasta" \
		-o "${sample_id}.genes.raw.gff" \
		-a "${sample_id}.proteins.faa" \
		-d "${sample_id}.cds.fna" \
		-f gff \
		-p meta

	awk -F '\t' 'BEGIN {OFS="\t"}
	/^#/ {print; next}
	NF == 9 {
	count[\$1]++
        name = "Name=" \$1 "_" count[\$1]

        if (\$9 == "" || \$9 == ".")
            \$9 = name
        else if (substr(\$9,1,1) == ";")
            \$9 = name \$9
        else
            \$9 = name ";" \$9

        print
	}' "${sample_id}.genes.raw.gff" > "${sample_id}.genes.gff"
    
	"""
	}

process EGGNOG {
	
	tag "$sample_id"

	container 'phase3:latest'

	cpus 30

	publishDir "${params.outdir}/functional_annotation", mode: 'copy'

	input:
	tuple val(sample_id), path(proteins)
	path eggnog_db
	
	output:
	tuple val(sample_id),
	path("${sample_id}.emapper.annotations"),
	emit: functional_results

	script:
	"""
	emapper.py \
        -i ${proteins} \
        --itype proteins \
        --output ${sample_id} \
        --output_dir . \
        --data_dir ${eggnog_db} \
        --cpu ${task.cpus}
	 """
	}

process AMRFINDER {

	tag "$sample_id"

	container 'phase3:latest'

	cpus 30

	publishDir "${params.outdir}/amrfinder", mode: 'copy'

	input:
	tuple val(sample_id), path(genes), path(proteins), path(assembly_dir)
	path amrfinder_db

	output:
	tuple val(sample_id),
	path("${sample_id}.amrfinder.tsv"),
	emit: amrfinder_results

	script:
	"""
	amrfinder \
		--protein ${proteins} \
		--nucleotide "${assembly_dir}/contigs.fasta" \
		--gff ${genes} \
		--annotation_format standard \
		--database "${amrfinder_db}" \
		--plus \
		--threads ${task.cpus} \
		--output ${sample_id}.amrfinder.tsv
	"""
	}





workflow TAXONOMIC_CLASSIFICATION{

	reads_ch = Channel.fromFilePairs(
		params.reads,
		size: 2,
		checkIfExists: true
		).map { sample_id, reads ->
		tuple(sample_id, reads[0], reads[1])
		}
		
	host_index_ch = Channel.value(file(params.ref_index))
	kraken_db_ch = Channel.value(file(params.kraken_db))

	FASTQC_RAW('raw', reads_ch)

	raw_reports = FASTQC_RAW.out.qc_zip
	.flatten()
	.collect()

	MULTIQC_RAW('raw', raw_reports)

	TRIMMOMATIC(reads_ch)

	FASTQC_TRIMMED('trimmed', TRIMMOMATIC.out.paired)

	trimmed_reports = FASTQC_TRIMMED.out.qc_zip
	.flatten()
	.collect()

	MULTIQC_TRIMMED('trimmed', trimmed_reports)

	HOST_DEPLETION(
		TRIMMOMATIC.out.paired,
		host_index_ch)
   
	host_depleted_pairs = HOST_DEPLETION.out.host_depleted.map {
				sample_id, r1, r2, log ->
				tuple(sample_id, r1, r2)
				}

	KRAKEN(
		host_depleted_pairs,
		kraken_db_ch)

	kraken_report = KRAKEN.out.kraken_results.map {
				sample_id, kraken_out, report ->
				tuple(sample_id, report)
				}

	BRACKEN(
		kraken_report,
		kraken_db_ch)
	}
	
	
workflow FUNCTIONAL_ANNOTATION{

	host_depleted_ch = Channel.fromFilePairs(
			params.host_depleted_reads,
			size: 2,
			checkIfExists: true
			).map { sample_id, reads ->
			tuple(sample_id, reads[0], reads[1])
			}
        
        METASPADES(host_depleted_ch)
        
	assembly_ch = METASPADES.out.assembly_output

	SEQKIT(assembly_ch)

	PRODIGAL(assembly_ch)

	prodigal_ch = PRODIGAL.out.prodigal_res

	eggnog_ch = prodigal_ch.map {
		sample_id, genes, proteins, cds ->
		tuple(sample_id, proteins)
		}

	eggnog_db_ch = Channel.value(file(params.eggnog_db))
	amrfinder_db_ch = Channel.value(file(params.amrfinder_db))	

	EGGNOG(eggnog_ch, eggnog_db_ch)

	amrfinder_ch = assembly_ch
		.join(prodigal_ch)
		.map {
		sample_id, assembly_dir, genes, proteins, cds ->
		tuple(sample_id, genes, proteins, assembly_dir)
		}

	AMRFINDER(amrfinder_ch, amrfinder_db_ch)
	}


workflow {

	if (params.entry_workflow == 'TAXONOMIC_CLASSIFICATION') {
		TAXONOMIC_CLASSIFICATION()
	}
	else if (params.entry_workflow == 'FUNCTIONAL_ANNOTATION') {
		FUNCTIONAL_ANNOTATION()
	}
	else {
		error "Set --entry_workflow to TAXONOMIC_CLASSIFICATION or FUNCTIONAL_ANNOTATION"
	}
}
