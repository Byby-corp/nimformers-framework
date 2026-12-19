FROM ubuntu:24.04
LABEL org.opencontainers.image.source="https://github.com/byby-corp/nimformers-framework"
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates glslc libvulkan1 libgomp1 \
    && rm -rf /var/lib/apt/lists/*
COPY linux/ /opt/nimformers/
COPY *-nimble.tar.gz /opt/nimformers/
ENV PATH="/opt/nimformers/bin:/opt/nimformers/lib:${PATH}" \
    NIMFORMERS_LIB=/opt/nimformers/lib/libnimformers.so \
    LD_LIBRARY_PATH=/opt/nimformers/lib
WORKDIR /work
ENTRYPOINT ["spectron-nexus"]
CMD ["--help"]
