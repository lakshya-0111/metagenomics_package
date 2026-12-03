# Base operating system
FROM ubuntu:24.04

# Prevent interactive installation prompts
ENV DEBIAN_FRONTEND=noninteractive

# Setting work directory
WORKDIR /opt/wrkdir

# Install Dependencies
RUN apt-get update && apt-get install -y \
	wget \
	perl \
	build-essential \
	libomp-dev \
	rsync \
	python3 \
	python-is-python3 \
	zlib1g-dev \
	ca-certificates \
	&& apt-get clean \
	&& rm -rf /var/lib/apt/lists/*

RUN wget -O kraken2-2.17.2.tar.gz \
    https://github.com/DerrickWood/kraken2/archive/refs/tags/2.17.2.tar.gz \
    && tar -xzf kraken2-2.17.2.tar.gz \
    && cd kraken2-2.17.2 \
    && ./install_kraken2.sh /usr/local/bin \
    && cd .. \
    && rm -rf kraken2-2.17.2 kraken2-2.17.2.tar.gz

RUN wget -O bracken-3.1.tar.gz \
	https://github.com/jenniferlu717/Bracken/archive/refs/tags/v3.1.tar.gz \
	&& tar -xzf bracken-3.1.tar.gz \
	&& mv Bracken-3.1 /opt/Bracken \
	&& cd /opt/Bracken \
	&& bash install_bracken.sh \
	&& ln -s /opt/Bracken/bracken /usr/local/bin/bracken \
	&& ln -s /opt/Bracken/bracken-build /usr/local/bin/bracken-build \
	&& rm -f /opt/wrkdir/bracken-3.1.tar.gz
