# syntax=docker/dockerfile:1

# glibc on purpose: bundled SQLite and rustls build fine on it, and distroless/cc
# brings the CA certificates needed to reach the provider.
FROM rust:1-trixie@sha256:e84068000361bf3d4a5ba2b7647f62893528b1eb9f847d7a23b493f5ce8ea254 AS build
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY crates crates
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked -p llm-gateway \
    && install -D target/release/llm-gateway /out/llm-gateway \
    && strip /out/llm-gateway \
    && install -d -m 700 -o 65532 -g 65532 /out/data

FROM gcr.io/distroless/cc-debian13:nonroot@sha256:46bae1955087b0be4992274c775bbc94896c664fad4a45c0ab0cbbb6d4cf47ea
COPY --from=build /out/llm-gateway /usr/local/bin/llm-gateway
COPY --from=build --chown=65532:65532 /out/data /data
ENV LLM_GATEWAY_DB=/data/llm-gateway.db \
    LLM_GATEWAY_SPHERES=/etc/assistant/spheres.toml \
    LLM_GATEWAY_LISTEN=0.0.0.0:8080
VOLUME /data
WORKDIR /data
EXPOSE 8080 8081
USER 65532:65532
ENTRYPOINT ["/usr/local/bin/llm-gateway"]
CMD ["serve"]
