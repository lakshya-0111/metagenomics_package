# Base operating system
FROM ubuntu:24.04

# Prevent interactive installation prompts
ENV DEBIAN_FRONTEND=noninteractive

# Setting work directory
WORKDIR /opt/wrkdir

# Install Java 25, Python3 and Bowtie2
RUN apt-get update && apt-get install -y \
	openjdk-25-jre-headless \
	fastqc \
	bowtie2 \
	samtools \
	gzip \
	unzip \
	python3 \
	python3-pip \
	wget \
	ca-certificates \
	&& apt-get clean \
	&& rm -rf /var/lib/apt/lists/*

#Download Multiqc
RUN pip install --break-system-packages multiqc

#Download Trimmomatic
RUN mkdir -p /opt/wrkdir/reference /opt/wrkdir/adapters \
    && wget -O trimmomatic.zip \
	https://github.com/usadellab/Trimmomatic/releases/download/v0.41/Trimmomatic-0.41.zip \
    && unzip trimmomatic.zip \
    && mv trimmomatic-0.41.jar ./trimmomatic.jar \
    && rm -rf trimmomatic.zip 

# Verify installations and reference files
RUN fastqc --version \
    && bowtie2 --version \
    && samtools --version \
    && java -version \
    && multiqc --version \
    && java -jar /opt/wrkdir/trimmomatic.jar -version
