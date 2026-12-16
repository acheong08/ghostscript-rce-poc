FROM docker.io/library/python:3.13.9-slim-bookworm@sha256:b685a4fa58bb19d1814d78a1ec0f0208f351452724f78b20212c984d6e124a34

ARG GHOSTPDL_COMMIT=2cde312f4554b42da25436671ac79ae75818363f

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential autoconf automake libtool pkg-config ca-certificates git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone https://github.com/ArtifexSoftware/ghostpdl.git . \
    && git checkout ${GHOSTPDL_COMMIT}

RUN ./autogen.sh --prefix=/opt/upstream --without-x --disable-cups --disable-gtk \
    && make -j"$(nproc)" \
    && make install

WORKDIR /poc
COPY run.sh ./
RUN chmod +x run.sh
ENTRYPOINT ["/bin/sh", "/poc/run.sh"]
