# Base operating system
FROM ubuntu:24.04

# Prevent interactive installation prompts
ENV DEBIAN_FRONTEND=noninteractive

# Setting work directory
WORKDIR /opt/wrkdir

# Install Java 25, Python3 and Bowtie2
RUN apt-get update && apt-get install -y \
	openjdk-25-jre-headless \
	build-essential \
        gzip \
        unzip \
        python3-full \
	python3-venv \
	python3-pip \
	zlib1g-dev \
	libbz2-dev \
	cmake \
	wget \
	curl \
	perl \
	libcurl4 \
	ncbi-blast+ \
	hmmer \
        ca-certificates \
        && apt-get clean \
        && rm -rf /var/lib/apt/lists/*

# Install Spades
RUN wget https://github.com/ablab/spades/archive/refs/tags/v4.3.0.tar.gz \
        && tar -xzf v4.3.0.tar.gz \
        && cd spades-4.3.0 \
        && PREFIX=/opt/spades bash spades_compile.sh \
        && test -x /opt/spades/bin/spades.py \
        && test -x /opt/spades/bin/metaspades.py \
        && cd /opt/wrkdir \
        && rm -rf spades-4.3.0 spades-4.3.0.tar.gz

# Add SPAdes to PATH
ENV PATH="/opt/spades/bin:${PATH}"

# Install Seqkit
RUN wget -O seqkit_linux_amd64.tar.gz \
	https://github.com/shenwei356/seqkit/releases/download/v2.10.1/seqkit_linux_amd64.tar.gz \
	&& tar -xzf seqkit_linux_amd64.tar.gz \
	&& install -m 755 seqkit /usr/local/bin/seqkit \
	&& rm -f seqkit seqkit_linux_amd64.tar.gz
 
# Install Prodigal
RUN wget -O prodigal-2.6.3.tar.gz \
	https://github.com/hyattpd/Prodigal/archive/refs/tags/v2.6.3.tar.gz \
	&& tar -xzf prodigal-2.6.3.tar.gz \
	&& cd Prodigal-2.6.3/ \
	&& make \
	&& install -m 755 prodigal /usr/local/bin/prodigal \
	&& cd /opt \
	&& rm -rf prodigal-2.6.3.tar.gz Prodigal-2.6.3/

# Install eggNOG-mapper
RUN python3 -m venv /opt/eggnog-venv \
        && /opt/eggnog-venv/bin/pip install --upgrade pip setuptools wheel \
	&& /opt/eggnog-venv/bin/pip install --only-binary=:all: \
        "biopython==1.83" \
        "psutil>=5.7.0" \
        "xlsxwriter>=1.4.3" \
	&& /opt/eggnog-venv/bin/pip install --no-deps eggnog-mapper \
		"https://github.com/eggnogdb/eggnog-mapper/archive/refs/tags/v2.1.14.tar.gz" \
        && rm -rf /root/.cache/pip

# Add HUMAnN to PATH
ENV PATH="/opt/eggnog-venv/bin:${PATH}"


# Install HumanN3
RUN python3 -m venv /opt/humann-venv \
	&& /opt/humann-venv/bin/pip install --upgrade pip setuptools wheel \
	&& /opt/humann-venv/bin/pip install --no-binary :all: humann \
	&& /opt/humann-venv/bin/pip install metaphlan \
	&& rm -rf /root/.cache/pip

# Add HUMAnN to PATH
ENV PATH="/opt/humann-venv/bin:${PATH}"

#Install AMRFinderPlus
RUN mkdir -p /opt/amrfinder/ \
        && wget -O /tmp/amrfinder.tar.gz\
                https://github.com/ncbi/amr/releases/download/amrfinder_v4.2.7/amrfinder_binaries_v4.2.7.tar.gz \
        && tar -xzf /tmp/amrfinder.tar.gz -C /opt/amrfinder \
        && find /opt/amrfinder -type f -executable \
        -exec install -m 755 {} /usr/local/bin/ \; \
        && rm -f /tmp/amrfinder.tar.gz


RUN spades.py --version \
	&& seqkit version \
	&& prodigal -v \
	&& emapper.py --version \
	&& amrfinder --version \
	&& humann --version \
	&& blastp -help \
	&& hmmsearch -h
