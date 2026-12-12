#!/usr/bin/env bash
# Usage: install-test.sh [package...]   (default: cosmic-desktop)
# Installs the locally built packages (work/repo) into a pristine ubuntu:24.04 container.
source "$(dirname "$0")/lib.sh"

REPO=$WORK/repo
pkgs=("${@:-cosmic-desktop}")

docker run --rm -v "$REPO:/repo:ro" -e DEBIAN_FRONTEND=noninteractive ubuntu:24.04 bash -euc '
  echo "deb [trusted=yes] file:/repo ./" > /etc/apt/sources.list.d/local.list
  apt-get update -qq
  apt-get install -y "$@"
  echo "--- installed from local repo:"
  dpkg-query -W -f "\${Package} \${Version}\n" | grep "+noble" | sort
  echo "--- unresolved shared libraries per binary:"
  for b in cosmic-comp cosmic-session cosmic-panel cosmic-settings cosmic-greeter cosmic-files cosmic-store cosmic-player; do
    printf "%-16s %s\n" "$b" "$(ldd "$(command -v "$b")" | grep -c "not found" || true)"
  done
' _ "${pkgs[@]}"
