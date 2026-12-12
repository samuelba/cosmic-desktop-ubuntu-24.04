# shellcheck shell=bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$ROOT/work
SRC=$WORK/src
OUT=$WORK/out
LOGS=$WORK/logs

EPOCH_TAG=${EPOCH_TAG:-epoch-1.12.0}
EPOCH_VERSION=${EPOCH_TAG#epoch-}
NOBLE_REV=${NOBLE_REV:-1}
DIST=noble
RUST_VERSION=1.97

IMAGE=cosmic-noble-builder
MAINTAINER_NAME="Samuel Bachmann"
MAINTAINER_EMAIL="samuel.bachmann@gmail.com"
SIGN_KEY=B0A649ABCFFBC8DE22AFD4B0FFEACF098909669F
PPA=ppa:samuel-bachmann/cosmic-epoch

JUST_MIN_VERSION=1.42

# components.tsv: name url commit (generated from cosmic-epoch)
# extras.tsv:     name url commit version (hand-pinned dependencies missing from noble)
COMPONENTS=$ROOT/components.tsv
EXTRAS=$ROOT/extras.tsv

mkdir -p "$SRC" "$OUT" "$LOGS"

die() { echo "error: $*" >&2; exit 1; }

component_field() {
  cat "$EXTRAS" "$COMPONENTS" | awk -F'\t' -v n="$1" -v c="$2" '$1 == n { print $c; exit }'
}

component_names() {
  cat "$EXTRAS" "$COMPONENTS" | cut -f1
}

package_version() {
  local upstream
  upstream=$(component_field "$1" 4)
  echo "${upstream:-$EPOCH_VERSION}+${DIST}${NOBLE_REV}"
}

ensure_in_builder() {
  [[ -f /.dockerenv ]] && return 0
  exec docker run --rm \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp -e EPOCH_TAG -e NOBLE_REV \
    -v "$ROOT:$ROOT" -w "$ROOT" \
    "$IMAGE" "$(realpath "$0")" "$@"
}
