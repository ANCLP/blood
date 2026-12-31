# syntax=docker/dockerfile:1

FROM debian:bookworm-slim AS sdk

ARG BLOOD_VERSION=latest
ENV BLOOD_CPU=generic \
    BLOOD_HOME="/root/.blood" \
    PATH="/root/.blood/bin:${PATH}"

LABEL org.opencontainers.image.title="blood-sdk" \
      org.opencontainers.image.description="Unofficial community SDK image for the Blood programming language (blood, clang-16, lld-16, musl-dev)" \
      org.opencontainers.image.source="https://github.com/anclp/blood" \
      org.opencontainers.image.licenses="MIT"

# Blood requires Clang 16+ and LLD on Linux; Debian Bookworm's unversioned `clang` defaults to 14.
# libc6-dev provides standard glibc CRT/headers for native linking; musl-dev enables static --target *-linux-musl builds.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    clang-16 \
    curl \
    git \
    libc6-dev \
    lld-16 \
    musl-dev \
    && ln -sf /usr/bin/clang-16 /usr/bin/clang \
    && ln -sf /usr/bin/clang++-16 /usr/bin/clang++ \
    && ln -sf /usr/bin/lld-16 /usr/bin/lld \
    && ln -sf /usr/bin/ld.lld-16 /usr/bin/ld.lld \
    && ln -sf /usr/bin/wasm-ld-16 /usr/bin/wasm-ld \
    && rm -rf /var/lib/apt/lists/*

# Install Blood toolchain (install.sh verifies SHA256SUMS.txt fail-closed)
RUN set -eu; \
    ver="${BLOOD_VERSION#v}"; \
    curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version "${ver}" --root "${BLOOD_HOME}"; \
    blood --version

WORKDIR /app
CMD ["blood", "--version"]

# Minimal glibc runtime image for running compiled Blood binaries
FROM debian:bookworm-slim AS runtime

LABEL org.opencontainers.image.title="blood-runtime" \
      org.opencontainers.image.description="Minimal Debian Bookworm runtime image for compiled Blood binaries" \
      org.opencontainers.image.source="https://github.com/anclp/blood" \
      org.opencontainers.image.licenses="MIT"

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
