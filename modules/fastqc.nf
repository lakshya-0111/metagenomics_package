process FASTQC {

    	tag "$sample_id"
    	
    	container 'phase1:latest'

    	publishDir path: { "${params.outdir}/qc/${stage}/" },
        	mode: 'copy'

    	input:
    	val stage
	tuple val(sample_id), path(r1), path(r2)

    	output:
    	path "*_fastqc.zip", emit: qc_zip
    	path "*_fastqc.html", emit: qc_html

    	script:
    	"""
    	fastqc ${r1} ${r2}
    	"""
	}
