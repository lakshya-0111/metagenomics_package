#!/usr/bin/env bash

set -euo pipefail

# DOCKER IMAGE CHECKS

echo "Checking required Docker images..."

# Phase 1 image
if docker image inspect phase1:latest >/dev/null 2>&1; then
    echo "[FOUND] phase1:latest"
    echo "Skipping Phase 1 image build."
else
    echo "[MISSING] phase1:latest"
    echo "Building Phase 1 Docker image..."

    docker build \
        -t phase1:latest \
        -f docker/phase1/Dockerfile docker/phase1/
fi

# Phase 2 image
if docker image inspect phase2:latest >/dev/null 2>&1; then
    echo "[FOUND] phase2:latest"
    echo "Skipping Phase 2 image build."
else
    echo "[MISSING] phase2:latest"
    echo "Building phase2 Docker image..."

    docker build \
        -t phase2:latest \
        -f docker/phase2/Dockerfile docker/phase2/
fi

# Phase 3 image
if docker image inspect phase3:latest >/dev/null 2>&1; then
    echo "[FOUND] phase3:latest"
    echo "Skipping Phase 3 image build."
else
    echo "[MISSING] phase3:latest"
    echo "Building phase3 Docker image..."

    docker build \
        -t phase3:latest \
        -f docker/phase3/Dockerfile docker/phase3/
fi

echo "Docker image checks completed."


REF_DIR="$PWD/resources/host_reference"
HOST_INDEX="$PWD/resources/host_index"
mkdir -p "$HOST_INDEX" "$REF_DIR"

while true; do
    read -r -p "Is the Bowtie2 host index available? [yes/no]: " input1

    case "${input1,,}" in

        yes|y)
                read -r -p "Enter the directory containing the index files: " path1
                cp "$path1"/* "$HOST_INDEX"/
                break
            ;;

        no|n)

        	echo "Downloading human reference genome (hg38)..."

                wget -O "$REF_DIR/hg38.fa.gz" \
                	https://hgdownload.soe.ucsc.edu/goldenPath/hg38/bigZips/hg38.fa.gz

                echo "Download completed."

                echo "Building Bowtie2 index..."

            	docker run --rm \
                	--cpus 30 \
                	-v "$REF_DIR:/reference:ro" \
                	-v "$HOST_INDEX:/index" \
                	phase1:latest \
                	bash -c '

                	set -euo pipefail

                    	bowtie2-build \
                        	--threads 30 \
                        	/reference/hg38.fa.gz \
                        	/index/host_ref

                    	echo "Bowtie2 index generated successfully."
                	'

            	echo "Host index generated successfully."
            	break
            	;;


        *)
            	echo "Invalid response. Enter yes or no."
            	;;

    esac

done


KRAKEN_DIR="$PWD/resources/kraken_db"
mkdir -p "$KRAKEN_DIR"

while true; do
    read -r -p "Is KRAKEN2 database available? [yes/no]: " input2

    case "${input2,,}" in

        yes|y)
            while true; do
                read -r -p "Enter the absolute path to the database directory: " path2

                if [[ -d "$path2" ]] &&
                   [[ -f "$path2/hash.k2d" ]] &&
                   [[ -f "$path2/taxo.k2d" ]] &&
                   [[ -f "$path2/opts.k2d" ]]; then

                    echo "Database files detected. Inspecting database..."

                    if docker run --rm \
                        -v "$path2:/db:ro" \
                        phase2:latest \
                        kraken2-inspect --db /db; then

                        echo "Kraken2 database validated successfully."
                        KRAKEN_DB_PATH="$path2"
                        break 2

		else
                        echo "Database inspection failed. Check the database."
                    fi

                else
                    echo "Invalid database directory. Required Kraken2 files were not found."
                fi
            done
            ;;

        no|n)
            echo "Downloading the Kraken2 PlusPF database..."

            if wget -O "$PWD/resources/kraken_db.tar.gz" \
                https://genome-idx.s3.amazonaws.com/kraken/k2_pluspf_20261022.tar.gz; then

                echo "Download completed."

                mkdir -p "$KRAKEN_DIR"

                if tar -xzf "$PWD/resources/kraken_db.tar.gz" -C "$KRAKEN_DIR"; then
                    	echo "Database extraction completed."

			if docker run --rm \
    			-v "$KRAKEN_DIR:/db:ro" \
			phase2:latest \
    			kraken2-inspect --db /db; then

    			echo "Kraken2 database validated successfully."
    			KRAKEN_DB_PATH="$KRAKEN_DIR"
			break
			else
    				echo "Database inspection failed."
			fi
                else
                    echo "Database extraction failed."
                    rm -f "$PWD/resources/kraken_db.tar.gz"
                fi

            else
                echo "Database download failed. Please try again."
                rm -f "$PWD/resources/kraken_db.tar.gz"
            fi
            ;;

        *)
            echo "Invalid response. Please enter yes or no."
            ;;
    esac
done


EGGNOG_DB_DIR="$PWD/resources/eggnog_db"
mkdir -p "$EGGNOG_DB_DIR"

while true; do
    read -r -p "Is EGGNOG database available? [yes/no]: " input3

    case "${input3,,}" in

        yes|y)
            while true; do
                read -r -p "Enter the absolute path to the database directory: " path3

                if [[ -d "$path3" ]] &&
                   [[ -f "$path3/eggnog.db" ]] &&
                   [[ -f "$path3/eggnog.taxa.db" ]]; then

                    echo "Database files detected."
                    EGGNOG_DB_PATH="$path3"
                    break 2

		else
                    echo "Invalid database directory. Required files were not found."
                fi
            done
            ;;

        no|n)
            echo "Downloading the EGGNOG database..."

            mkdir -p "$EGGNOG_DB_DIR"

            docker run --rm \
        	-v "$EGGNOG_DB_DIR:$PWD/resources/eggnog_db" \
        	phase3:latest \
        	python download_eggnog_data.py \
        	-y \
        	--data_dir "$EGGNOG_DB_DIR"

             echo "Download completed."

             EGGNOG_DB_PATH="$EGGNOG_DB_DIR"
             ;;

        *)
            echo "Invalid response. Please enter yes or no."
            ;;
    esac
done



AMRFINDER_DB_DIR="$PWD/resources/amrfinder_db"
mkdir -p "$AMRFINDER_DB_DIR"

while true; do
    read -r -p "Is AMRFINDER database available? [yes/no]: " input4

    case "${input4,,}" in

        yes|y)
            while true; do
                read -r -p "Enter the absolute path to the database directory: " path4

                if [[ -d "$path4" ]] &&
                   [[ -f "$path4/latest/version.txt" ]] &&
                   [[ -f "$path4/latest/database_format_version.txt" ]] &&
                   [[ -f "$path4/latest/AMRProt.fa.phr" ]]; then

                    echo "Database files detected."
                    AMRFINDER_DB_PATH="$path4/latest"
                    break 2

		else
                    echo "Invalid database directory. Required files were not found."
                fi
            done
            ;;

        no|n)
		echo "Downloading the AMRFINDER database..."

            	mkdir -p "$AMRFINDER_DB_DIR"

		docker run --rm \
    			-v "$(pwd)/resources/amrfinder_db:/data/amrfinder_db" \
			phase3:latest \
	    		amrfinder_update -d /data/amrfinder_db
		echo "Download completed."

		AMRFINDER_DB_PATH="$AMRFINDER_DB_DIR/latest"
        ;;

        *)
		echo "Invalid response. Please enter yes or no."
        ;;
    esac
done


mkdir -p "$PWD/results"

echo ""
echo "======================================"
echo "Resource preparation completed."
echo "Starting metagenomics pipeline..."
echo "======================================"

nextflow run main.nf \
    --entry_workflow TAXONOMIC_CLASSIFICATION \
    --reads "$PWD/data/*_{R1,R2}.fastq.gz" \
    --ref_index "$HOST_INDEX" \
    --kraken_db "$KRAKEN_DB_PATH" \
    --outdir "$PWD/results"

echo ""
echo "======================================"
echo "Taxonomic Classification is completed."
echo "======================================"

while true; do
	read -r -p "Do you want functional annotation [For Whole Genome Metagenome Only] [yes/no]: " input5

	case "${input5,,}" in

		yes|y)
			echo "Initiating functional annotation."
			nextflow run main.nf \
	    			--entry_workflow FUNCTIONAL_ANNOTATION \
	    			--host_depleted_reads "$PWD/results/host_depleted/*_host_depleted_R{1,2}.fastq.gz" \
	    			--eggnog_db "$EGGNOG_DB_PATH" \
	    			--amrfinder_db "$AMRFINDER_DB_PATH" \
	    			--outdir "$PWD/results"
	    		echo "Functional Annotation is completed. Exiting..."
	    		break
	    	;;

	    	no|n)
	    		echo "Exiting the pipeline."
	    		break
	    	;;

	    	*)
		    echo "Invalid response. Please enter yes or no."
		    ;;
	esac
done
