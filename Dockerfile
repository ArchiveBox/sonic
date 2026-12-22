FROM rust:1-slim-bookworm AS build
RUN apt-get update && apt-get install -y --no-install-recommends clang git make g++ && rustup component add rustfmt
WORKDIR /app
COPY . /app
RUN cargo build --locked --release -p sonic-server --bin sonic && strip target/release/sonic

# Keep the original archivebox/sonic volume layout and password variable so
# existing containers can upgrade without changing their Compose files.
RUN sed -e 's|^inet = .*|inet = "0.0.0.0:1491"|' \
        -e 's|^auth_password = .*|auth_password = "${env.SEARCH_BACKEND_PASSWORD}"|' \
        -e 's|\./data/store/|/var/lib/sonic/store/|g' config.cfg > /etc/sonic.cfg

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends libstdc++6 && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/target/release/sonic /usr/local/bin/sonic
COPY --from=build /etc/sonic.cfg /etc/sonic.cfg
EXPOSE 1491
CMD ["/usr/local/bin/sonic", "-c", "/etc/sonic.cfg"]
