#!/usr/bin/env bash
# Usage: test-build.sh <component>...
# Builds binaries from work/out/<component>/*.dsc in a fresh noble container without network,
# then adds them to the local apt repo work/repo (used for inter-package build-deps).
source "$(dirname "$0")/lib.sh"

REPO=$WORK/repo
BUILD=$WORK/build
mkdir -p "$REPO" "$BUILD"

refresh_repo() {
  docker run --rm --user "$(id -u):$(id -g)" -v "$REPO:$REPO" -w "$REPO" "$IMAGE" \
    bash -c 'dpkg-scanpackages --multiversion . /dev/null > Packages 2>/dev/null'
}

build_one() {
  local name=$1 dsc start
  dsc=$(compgen -G "$OUT/$name/*.dsc" | head -1 || true)
  [[ -n $dsc ]] || { echo "skip $name: no source package"; return 0; }

  rm -rf "${BUILD:?}/$name" && mkdir -p "$BUILD/$name"
  refresh_repo
  cid=$(docker run -d --rm -v "$WORK:$WORK" -e DEBIAN_FRONTEND=noninteractive "$IMAGE" sleep infinity)
  trap 'docker rm -f "${cid:-}" >/dev/null 2>&1' EXIT

  docker exec --user "$(id -u):$(id -g)" -w "$BUILD/$name" "$cid" \
    dpkg-source -x "$dsc" src
  docker exec -w /tmp "$cid" bash -euc "
    echo 'deb [trusted=yes] file:$REPO ./' > /etc/apt/sources.list.d/local.list
    apt-get update -qq
    mk-build-deps -i -r -t 'apt-get -y --no-install-recommends' '$BUILD/$name/src/debian/control'
  "
  docker network disconnect bridge "$cid"

  start=$(date +%s)
  docker exec --user "$(id -u):$(id -g)" -w "$BUILD/$name/src" \
    -e HOME=/tmp -e PATH=/usr/sbin:/usr/bin:/sbin:/bin \
    "$cid" dpkg-buildpackage -b -us -uc
  echo "$name built in $(( $(date +%s) - start ))s"

  docker rm -f "$cid" >/dev/null
  cp "$BUILD/$name"/*.deb "$REPO/"
  refresh_repo
}

names=("$@")
[[ ${#names[@]} -gt 0 ]] || mapfile -t names < <(component_names)
for name in "${names[@]}"; do
  build_one "$name"
done
