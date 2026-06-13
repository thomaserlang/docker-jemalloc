FROM debian:trixie-slim AS builder

ARG JEMALLOC_VERSION
ARG JEMALLOC_SHA256
ARG JEMALLOC_CONFIGURE_FLAGS="--enable-prof --enable-stats --enable-debug --enable-fill"

RUN test -n "${JEMALLOC_VERSION}" && \
    test -n "${JEMALLOC_SHA256}" && \
    apt-get update && \
    apt-get install -y --no-install-recommends wget gcc make libc6-dev bzip2 ca-certificates && \
    wget -q "https://github.com/jemalloc/jemalloc/releases/download/${JEMALLOC_VERSION}/jemalloc-${JEMALLOC_VERSION}.tar.bz2" && \
    echo "${JEMALLOC_SHA256}  jemalloc-${JEMALLOC_VERSION}.tar.bz2" | sha256sum -c - && \
    tar -xjf "jemalloc-${JEMALLOC_VERSION}.tar.bz2" && \
    rm "jemalloc-${JEMALLOC_VERSION}.tar.bz2" && \
    cd "jemalloc-${JEMALLOC_VERSION}" && \
    ./configure ${JEMALLOC_CONFIGURE_FLAGS} && \
    make -j"$(nproc)" && \
    make install && \
    cd / && \
    rm -rf "jemalloc-${JEMALLOC_VERSION}" && \
    apt-get purge -y --auto-remove wget gcc make libc6-dev bzip2 && \
    rm -rf /var/lib/apt/lists/* /usr/share/doc /usr/share/man

FROM debian:trixie-slim

ARG JEMALLOC_VERSION
ARG JEMALLOC_CONFIGURE_FLAGS="--enable-prof --enable-stats --enable-debug --enable-fill"

LABEL org.opencontainers.image.title="jemalloc" \
      org.opencontainers.image.description="jemalloc built from upstream release source" \
      org.opencontainers.image.source="https://github.com/jemalloc/jemalloc" \
      org.opencontainers.image.version="${JEMALLOC_VERSION}"

COPY --from=builder /usr/local/bin/jemalloc-config /usr/local/bin/jemalloc-config
COPY --from=builder /usr/local/bin/jemalloc.sh /usr/local/bin/jemalloc.sh
COPY --from=builder /usr/local/bin/jeprof /usr/local/bin/jeprof
COPY --from=builder /usr/local/include/jemalloc /usr/local/include/jemalloc
COPY --from=builder /usr/local/lib/libjemalloc.so.2 /usr/local/lib/libjemalloc.so.2
COPY --from=builder /usr/local/lib/libjemalloc.so /usr/local/lib/libjemalloc.so
COPY --from=builder /usr/local/lib/pkgconfig/jemalloc.pc /usr/local/lib/pkgconfig/jemalloc.pc

ENV JEMALLOC_VERSION="${JEMALLOC_VERSION}" \
    JEMALLOC_CONFIGURE_FLAGS="${JEMALLOC_CONFIGURE_FLAGS}" \
    LD_PRELOAD="/usr/local/lib/libjemalloc.so.2"

CMD ["jemalloc-config", "--version"]
