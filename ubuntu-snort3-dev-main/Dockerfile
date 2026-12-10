ARG UBUNTU_VERSION=24.04
FROM ubuntu:${UBUNTU_VERSION}

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=UTC \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# Install Snort 3 and libDAQ build dependencies
RUN \
    apt-get update && \
    apt-get install --no-install-recommends -y \
        asciidoc \
        autoconf \
        automake \
        bison \
        build-essential \
        ca-certificates \
        checkinstall \
        cmake \
        curl \
        dblatex \
        flex \
        g++ \
        gawk \
        gdb \
        git \
        libcpputest-dev \
        libdumbnet-dev \
        libfl-dev \
        libflatbuffers-dev \
        libgoogle-perftools-dev \
        libhwloc-dev \
        libhyperscan-dev \
        libjemalloc-dev \
        libluajit-5.1-dev \
        liblzma-dev \
        libmnl-dev \
        libnetfilter-queue-dev \
        libpcap-dev \
        libpcre2-dev \
        libsafec-dev \
        libssl-dev \
        libtirpc-dev \
        libtool \
        libunwind-dev \
        make \
        nano \
        pkg-config \
        python3 \
        python3-pip \
        sudo \
        uuid-dev \
        vim \
        w3m \
        wget \
        zlib1g-dev \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Create snorty user with password 'oink'
RUN useradd -m -s /bin/bash snorty && \
    echo "snorty:oink" | chpasswd && \
    usermod -aG sudo snorty

USER snorty
WORKDIR /home/snorty
