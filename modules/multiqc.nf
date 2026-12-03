process MULTIQC {

	container 'phase1:latest'

	publishDir path: { "${params.outdir}/qc/${stage}/" },
		mode: 'copy'

	input:
	val stage
	path qc_reports

	output:
	path "multiqc_report.html", emit: html_report
	path "multiqc_data", emit: qc_data

	script:
	"""
	multiqc ${qc_reports.join(' ')} --outdir . --force
	"""
	}
