FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates git git-lfs curl jq xz-utils \
      build-essential devscripts debhelper equivs fakeroot lintian \
      dput gnupg just \
      rustc-1.97 cargo-1.97 \
 && rm -rf /var/lib/apt/lists/*

ENV PATH=/usr/lib/rust-1.97/bin:$PATH

# noble's just 1.21 cannot parse current COSMIC justfiles; this one is only used to vendor sources.
# Binary builds get just from the PPA (extras.tsv).
RUN CARGO_HOME=/tmp/cargo cargo install just --version 1.42.4 --locked --root /usr/local \
 && rm -rf /tmp/cargo
