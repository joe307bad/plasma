# Plasma's documentation at https://plasma.joebad.com: built from site/ with Blood on Linux, then
# served as static files by Caddy. Build it from the repository's root:
#   flyctl deploy --config site/fly/fly.toml
FROM debian:trixie-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl clang lld git \
    && clang --version | head -1 \
    && rm -rf /var/lib/apt/lists/*
ARG BLOOD=0.0.23
ARG BLOOD_SHA256=22bc7b4896607dfc0d69dab91db54416b94367b81646e77d12054f682866ec9a
RUN curl -fsSLo /tmp/blood.tar.gz "https://github.com/anomalyco/blood/releases/download/v$BLOOD/blood-$BLOOD-linux-x86_64.tar.gz" \
    && echo "$BLOOD_SHA256  /tmp/blood.tar.gz" | sha256sum -c - \
    && mkdir /opt/blood && tar -xzf /tmp/blood.tar.gz -C /opt/blood && rm /tmp/blood.tar.gz
ENV PATH="/opt/blood:$PATH" BLOOD_CC=clang
WORKDIR /src
COPY . .
RUN blood pkg fetch && blood build site.main -o target/site-build && target/site-build target/site-dist

FROM caddy:2-alpine
COPY site/fly/Caddyfile /etc/caddy/Caddyfile
COPY --from=build /src/target/site-dist /site
