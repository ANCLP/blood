# Blood Language Docker Image (Community-Maintained)

> **Unofficial Image Notice:** This repository provides community-maintained Docker images for the [Blood programming language](https://blood-lang.org) ([`anomalyco/blood`](https://github.com/anomalyco/blood)). It is not affiliated with or endorsed by Anomaly. Upstream Blood is currently **early pre-alpha** with no backward compatibility guarantees prior to 1.0 (see upstream warnings regarding `std.crypto` and `tls`).

Multi-architecture (`linux/amd64` and `linux/arm64`) container images designed to give Blood projects a familiar, Go-like multi-stage Docker build workflow.

## Available Images & Tags

Published to both **GitHub Container Registry** and **Docker Hub**:

- `ghcr.io/anclp/blood:<tag>`
- `devjayaditya/blood:<tag>`

| Tag | Target | Contents |
| --- | --- | --- |
| `:latest`, `:sdk`, `:<version>` | `sdk` | Debian Bookworm Slim + `blood`, `clang-16`, `lld-16`, `wasm-ld`, `libc6-dev`, `musl-dev`, `git`, `ca-certificates`, `BLOOD_CPU=generic` |
| `:runtime`, `:<version>-runtime` | `runtime` | Minimal Debian Bookworm Slim + `ca-certificates` for running compiled glibc Blood binaries |

## Quick Start

Verify the installed toolchain:

```sh
docker run --rm ghcr.io/anclp/blood:latest blood --version
```

Compile and test a local project mounted into the container:

```sh
docker run --rm -v "$PWD:/app" -w /app ghcr.io/anclp/blood:latest \
  sh -c "blood check && blood test"
```

## Multi-Stage Build (Go-Style Workflow)

### 1. Standard Native Build (`:runtime`)

By default on Linux, `blood build` links against glibc, so copy the compiled binary into `:runtime`:

```dockerfile
# syntax=docker/dockerfile:1

FROM ghcr.io/anclp/blood:latest AS builder

WORKDIR /src
COPY package.blood package.lock* ./
# Fetch dependencies first for better Docker layer caching (when using external deps)
RUN --mount=type=cache,target=/root/.cache/blood \
    blood pkg fetch || true

COPY . .
RUN --mount=type=cache,target=/root/.cache/blood \
    blood check && \
    blood build --release -o /out/app

FROM ghcr.io/anclp/blood:runtime

COPY --from=builder /out/app /usr/local/bin/app
ENTRYPOINT ["/usr/local/bin/app"]
```

### 2. Static `musl` Build (`scratch` or `alpine`)

The SDK image includes `musl-dev`, so you can cross-compile a static Linux binary and run it in `scratch` or `alpine`:

```dockerfile
FROM ghcr.io/anclp/blood:latest AS builder

WORKDIR /src
COPY . .
RUN blood build --release --target x86_64-unknown-linux-musl -o /out/app

FROM scratch
COPY --from=builder /out/app /app
ENTRYPOINT ["/app"]
```

*(For `linux/arm64` hosts, pass `--target aarch64-unknown-linux-musl` or map `TARGETARCH` in BuildKit.)*

### 3. WebAssembly Build

`wasm-ld` is pre-installed in the SDK image:

```sh
docker run --rm -v "$PWD:/app" -w /app ghcr.io/anclp/blood:latest \
  blood build --target wasm32-wasip1 -o app.wasm
```

## Configuration Notes

- **`BLOOD_CPU=generic`:** Set by default in `:sdk` so compiled binaries run across older cloud vCPUs without AVX2/newer ISA crashes. Override with `ENV BLOOD_CPU=native` (or `--build-arg`) if targeting specific hardware.
- **Version Pinning:** Pin a specific Blood release with `FROM ghcr.io/anclp/blood:0.0.28` or build locally with `--build-arg BLOOD_VERSION=0.0.28`.

## Publishing Setup (Maintainers)

1. **GHCR (`ghcr.io/anclp/blood`):** Works automatically via `GITHUB_TOKEN` (`packages: write`).
2. **Docker Hub (`devjayaditya/blood`):** Add `DOCKERHUB_TOKEN` in **Settings -> Secrets and variables -> Actions** (and optionally `DOCKERHUB_USERNAME` variable, defaulting to `devjayaditya`). Without `DOCKERHUB_TOKEN`, the workflow still builds and publishes to GHCR.
3. **Triggering builds:** Runs on pushes to `main`, `v*` tags, pull requests (smoke test only), weekly cron (`0 0 * * 0`), or manual `workflow_dispatch`.

## Upstream & License

- Upstream Blood Language: [anomalyco/blood](https://github.com/anomalyco/blood) ([MIT License](https://github.com/anomalyco/blood/blob/dev/LICENSE))
- This repository: [MIT License](LICENSE)
