# Automated Metagenomic Sequencing Analysis Pipeline

A Nextflow-based metagenomic analysis pipeline integrating quality control, read preprocessing, host read depletion, taxonomic classification, metagenomic assembly, gene prediction, functional annotation, and antimicrobial resistance detection.

The pipeline uses Docker containers to provide isolated software environments and Nextflow to manage workflow execution.

## 1. Overview

This pipeline is designed to process paired-end metagenomic sequencing data through two independently executable workflows:

- **Taxonomic Classification:** Quality assessment, adapter and quality trimming, host read depletion, taxonomic classification, and abundance estimation.
- **Functional Annotation:** Metagenomic assembly, assembly statistics, gene prediction, functional annotation, and antimicrobial resistance identification.

The workflows can be executed independently depending on the analysis requirements.

## 2. Pipeline Architecture

### Workflow 1: Taxonomic Classification

```text
Paired-end FASTQ files
          |
          v
       FastQC
      (Raw Reads)
          |
          v
       MultiQC
      (Raw Reads)
          |
          v
     Trimmomatic
  (Adapter/Quality Trimming)
          |
          v
       FastQC
    (Trimmed Reads)
          |
          v
       MultiQC
    (Trimmed Reads)
          |
          v
     Bowtie2 + Samtools
      (Host Depletion)
          |
          v
       Kraken2
  (Taxonomic Classification)
          |
          v
       Bracken
   (Abundance Estimation)
```

**Tools used:**
- FastQC – Read quality assessment.
- MultiQC – Aggregation of quality control reports.
- Trimmomatic – Adapter removal and quality trimming.
- Bowtie2 – Alignment against the host reference genome.
- Samtools – Extraction of host-depleted paired-end reads.
- Kraken2 – K-mer-based taxonomic classification.
- Bracken – Taxonomic abundance estimation.

### Workflow 2: Functional Annotation

```text
Host-depleted FASTQ files
          |
          v
      MetaSPAdes
  (Metagenomic Assembly)
          |
          v
        SeqKit
   (Assembly Statistics)
          |
          v
       Prodigal
     (Gene Prediction)
          |
          +----------------------+
          |                      |
          v                      v
    eggNOG-mapper           AMRFinderPlus
 (Functional Annotation)  (AMR Identification)
```

**Tools used:**
- MetaSPAdes – Metagenomic assembly.
- SeqKit – Assembly statistics.
- Prodigal – Gene prediction using metagenomic mode.
- eggNOG-mapper – Functional annotation of predicted proteins.
- AMRFinderPlus – Identification of antimicrobial resistance genes and associated determinants.

## 3. Repository Structure

```text
metagenomics_package/
│
├── main.nf
├── nextflow.config
├── metaG.sh
│
├── modules/
│   ├── fastqc.nf
│   └── multiqc.nf
│
├── docker/
│   ├── phase1/
│   │   └── Dockerfile
│   ├── phase2/
│   │   └── Dockerfile
│   └── phase3/
│       └── Dockerfile
│
├── data/
│   └── Sample_R1.fastq.gz
│       Sample_R2.fastq.gz
│
├── resources/
│   ├── host_reference/
│   ├── host_index/
│   ├── kraken_db/
│   ├── eggnog_db/
│   └── amrfinder_db/
│
└── results/
```

**Note:** 
1. The `data/` directory contains user-provided sequencing data.
2. The `resources/` directory shall hold the reference resources (databases) which will be automatically downloaded if not present locally. 
3. The `results/` directory contains generated outputs. 
4. These are not distributed as part of the source-code repository.

## 4. Requirements

The following software is required on the host system:

| Software | Purpose |
|---|---|
| Nextflow | Workflow orchestration |
| Docker | Containerized software environments |
| Bash | Pipeline execution script |


Docker must be running before pipeline execution.

The pipeline uses three Docker images:

| Image | Purpose |
|---|---|
| `phase1:latest` | Read preprocessing and host depletion |
| `phase2:latest` | Kraken2 and Bracken |
| `phase3:latest` | Assembly and functional annotation |

The `metaG.sh` script checks whether these images exist locally and builds missing images from their respective Dockerfiles.

## 5. Input Requirements

The pipeline accepts paired-end, gzip-compressed FASTQ files.

Input files should follow this naming convention:

```text
data/
├── Sample1_R1.fastq.gz
├── Sample1_R2.fastq.gz
├── Sample2_R1.fastq.gz
└── Sample2_R2.fastq.gz
```

The default input pattern is:

```groovy
reads = "data/*_{R1,R2}.fastq.gz"
```

Each sample must have matching forward (R1) and reverse (R2) reads.

For functional annotation, the input consists of paired-end host-depleted FASTQ files:

```text
results/host_depleted/
├── Sample1_host_depleted_R1.fastq.gz
├── Sample1_host_depleted_R2.fastq.gz
├── Sample2_host_depleted_R1.fastq.gz
└── Sample2_host_depleted_R2.fastq.gz
```

## 6. Reference Databases

The pipeline requires the following reference resources:

| Database/resource | Purpose |
|---|---|
| Human reference genome (hg38) | Host read depletion |
| Bowtie2 index | Alignment against the host reference |
| Kraken2 database | Taxonomic classification |
| Bracken-compatible database | Taxonomic abundance estimation |
| eggNOG database | Functional annotation |
| AMRFinderPlus database | Antimicrobial resistance identification |

### Database preparation

The `metaG.sh` script provides interactive resource preparation.

It allows users to:

1. Provide an existing Bowtie2 index or download the hg38 reference and generate an index.
2. Provide an existing Kraken2 database or download the configured PlusPF database.
3. Provide an existing eggNOG database or download database resources.
4. Provide an existing AMRFinderPlus database or update it.


## 7. Installation

### Step 1: Clone the repository

```bash
git clone https://github.com/lakshya-0111/metagenomics_package.git

cd metagenomics_package
```


### Step 2: Install prerequisites

Ensure Nextflow and Docker are installed and accessible from the terminal.

Verify installations:

```bash
nextflow -version
docker --version
```

### Step 3: Prepare input data

Create the input directory:

```bash
mkdir -p data
```

Place paired-end FASTQ files inside `data/`, following the naming convention described above.

### Step 4: Prepare reference resources and Docker images

Make the execution script executable:

```bash
chmod +x metaG.sh
```

Execute:

```bash
./metaG.sh
```

The script checks and builds the required Docker images and interactively prepares the reference resources before launching the taxonomic classification workflow.

## 8. Running the Pipeline

The pipeline supports independent execution of both workflows through the `entry_workflow` parameter.

### A. Taxonomic Classification

Using the execution script:

```bash
./metaG.sh
```

Alternatively, execute Nextflow directly:

```bash
nextflow run main.nf \
    --entry_workflow TAXONOMIC_CLASSIFICATION \
    --reads "data/*_{R1,R2}.fastq.gz" \
    --ref_index "resources/host_index/" \
    --kraken_db "resources/kraken_db/" \
    --outdir "results"
```

The Bowtie2 index and Kraken2 database must already be prepared when using direct execution.

### B. Functional Annotation

Functional annotation requires host-depleted paired-end reads generated by the taxonomic workflow.

Execute:

```bash
nextflow run main.nf \
    --entry_workflow FUNCTIONAL_ANNOTATION \
    --host_depleted_reads "results/host_depleted/*_host_depleted_R{1,2}.fastq.gz" \
    --eggnog_db "resources/eggnog_db/" \
    --amrfinder_db "resources/amrfinder_db/latest" \
    --outdir "results"
```

The required databases and host-depleted FASTQ files must be available before execution.

## 9. Output Structure

The pipeline generates the following output directories.

### Taxonomic classification outputs

| Directory | Contents |
|---|---|
| `results/fastqc/` | Raw and trimmed FastQC reports (subject to module configuration) |
| `results/multiqc/` | Aggregated MultiQC reports (subject to module configuration) |
| `results/trimmed/` | Trimmed paired and unpaired FASTQ files |
| `results/host_depleted/` | Host-depleted paired FASTQ files and Bowtie2 logs |
| `results/result_kraken/` | Kraken2 classification outputs and taxonomic reports |
| `results/result_bracken/` | Bracken abundance estimates and reports |

### Functional annotation outputs

| Directory | Contents |
|---|---|
| `results/assembly/` | MetaSPAdes assembly outputs |
| `results/assembly/qc/` | Assembly statistics generated by SeqKit |
| `results/prodigal_results/` | Predicted genes, proteins, and coding sequences |
| `results/functional_annotation/` | eggNOG-mapper annotation results |
| `results/amrfinder/` | AMRFinderPlus output tables |

### Nextflow execution reports

| File | Description |
|---|---|
| `results/pipeline_report.html` | Execution report |
| `results/pipeline_timeline.html` | Process execution timeline |
| `results/pipeline_trace.txt` | Process-level execution trace |

## 10. Configuration

The default configuration is defined in `nextflow.config`.

```groovy
params {
    reads = "data/*_{R1,R2}.fastq.gz"
    outdir = "results"
}
```

Additional parameters for the workflows are defined in `main.nf`, including:

| Parameter | Description |
|---|---|
| `entry_workflow` | Selects the workflow to execute |
| `reads` | Paired-end input FASTQ pattern |
| `host_depleted_reads` | Host-depleted FASTQ pattern |
| `ref_index` | Bowtie2 host index directory |
| `kraken_db` | Kraken2 database directory |
| `eggnog_db` | eggNOG database directory |
| `amrfinder_db` | AMRFinderPlus database directory |
| `outdir` | Output directory |

Parameters can be overridden through the Nextflow command line using `--parameter_name value`.

## 11. Computational Requirements

The pipeline uses parallel execution for computationally intensive processes.

The current workflow configuration includes:

- Up to 30 CPUs for several analysis processes.
- 128 GB memory allocated to MetaSPAdes assembly.
- Docker-based execution environments.

Actual computational requirements depend on sequencing depth, sample complexity, database size, and assembly characteristics.

Ensure sufficient CPU, RAM, and storage are available before running the pipeline.

## 12. Reproducibility and Execution Management

Nextflow manages process execution, intermediate files, and workflow dependencies.

Docker containers provide isolated environments for the analysis tools.

The pipeline also generates execution reports, timelines, and process traces to support workflow monitoring and troubleshooting.

## 13. Limitations and Considerations

- The pipeline currently supports paired-end FASTQ input.
- Host depletion depends on the availability and suitability of the selected host reference genome.
- Taxonomic classification depends on the Kraken2 database and its associated Bracken database configuration.
- Functional annotation requires pre-existing host-depleted FASTQ files.
- Database downloads and preparation may require substantial storage and network bandwidth.
- Computational requirements vary with sample size and sequencing depth.
- Software and database versions should be recorded for reproducible research.

## 14. Acknowledgements

This pipeline integrates several established bioinformatics tools for metagenomic sequencing analysis.

Please refer to the respective software publications and documentation when using this pipeline in research.

## 15. Citation

If this pipeline is used in research, please cite the relevant software publications and databases, including:

- Nextflow
- FastQC
- MultiQC
- Trimmomatic
- Bowtie2
- Samtools
- Kraken2
- Bracken
- MetaSPAdes
- SeqKit
- Prodigal
- eggNOG-mapper
- AMRFinderPlus

---

**Project:** Automated Metagenomic Sequencing Analysis Pipeline  
**Workflow manager:** Nextflow  
**Execution environment:** Docker  
**Input:** Paired-end FASTQ files  
**Analysis:** Taxonomic classification and functional annotation
