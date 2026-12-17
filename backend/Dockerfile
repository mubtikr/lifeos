# syntax=docker/dockerfile:1
# Gate 7: multi-stage build, distroless runtime, image target < 40 MB.
FROM rust:1-slim-bookworm AS builder
WORKDIR /app
COPY backend/Cargo.toml backend/Cargo.lock ./
COPY backend/crates ./crates
COPY backend/migrations ./migrations
COPY backend/src ./src
RUN cargo build --release --locked

FROM gcr.io/distroless/cc-debian12
COPY --from=builder /app/target/release/lifeos-backend /usr/local/bin/lifeos-backend
ENV PORT=8080
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/lifeos-backend"]
