#!/usr/bin/env bash
# Usage: build-source.sh <component>...
# Vendors crates (needs network) and writes an unsigned source package to work/out/<component>/.
source "$(dirname "$0")/lib.sh"
ensure_in_builder "$@"

build_one() {
  local name=$1 dir=$SRC/$1 dest=$OUT/$1 source version
  [[ -d $dir/debian ]] || { echo "skip $name: no debian/"; return 0; }
  source=$(cd "$dir" && dpkg-parsechangelog -S Source)
  version=$(cd "$dir" && dpkg-parsechangelog -S Version)
  [[ $version == "$(package_version "$name")" ]] || die "$name is not patched (version $version)"

  rm -f "$SRC/${source}_"*
  (
    cd "$dir"
    if [[ -d .git ]]; then
      export SOURCE_GIT_HASH=$(git rev-parse HEAD)
      export SOURCE_DATE_EPOCH=$(git log -1 --format=%ct)
    fi
    dpkg-buildpackage -S -d -us -uc -I
  )
  if [[ -f $dir/Cargo.lock ]] && ! tar tf "$dir/vendor.tar" 2>/dev/null | grep '^vendor/[^/]*/$' >/dev/null; then
    die "$name: vendor.tar has no crates (cargo vendor failed?)"
  fi
  rm -rf "$dest" && mkdir -p "$dest"
  mv "$SRC/${source}_${version}"* "$dest/"
  ls -la "$dest"
}

names=("$@")
[[ ${#names[@]} -gt 0 ]] || mapfile -t names < <(component_names)
for name in "${names[@]}"; do
  build_one "$name"
done
