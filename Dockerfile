# syntax=docker/dockerfile:1

# glibc on purpose: bundled SQLite and rustls build fine on it, and distroless/cc
# brings the CA certificates needed to reach the provider.
FROM rust:1-trixie@sha256:df62ac7989cb1de3fe91497ed50fdb5148534baafcb75bdabef0a5f7b965f7a2 AS build
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY crates crates
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked -p llm-gateway \
    && install -D target/release/llm-gateway /out/llm-gateway \
    && strip /out/llm-gateway \
    && install -d -m 700 -o 65532 -g 65532 /out/data

FROM gcr.io/distroless/cc-debian13:nonroot@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd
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
