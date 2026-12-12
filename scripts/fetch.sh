#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
ensure_in_builder "$@"
git lfs install --skip-repo >/dev/null

names=("$@")
[[ ${#names[@]} -gt 0 ]] || mapfile -t names < <(component_names)

for name in "${names[@]}"; do
  url=$(component_field "$name" 2)
  commit=$(component_field "$name" 3)
  [[ -n $url ]] || die "unknown component: $name"
  dir=$SRC/$name
  if [[ $url == local ]]; then
    rm -rf "$dir" && cp -a "$ROOT/packages/$name" "$dir"
    echo "$name @ local"
    continue
  fi
  if [[ ! -d $dir/.git ]]; then
    git clone -q --filter=blob:none --no-checkout "$url" "$dir"
  fi
  git -C "$dir" fetch -q origin "$commit" 2>/dev/null || git -C "$dir" fetch -q origin
  git -C "$dir" checkout -q -f --detach "$commit"
  git -C "$dir" clean -qfdx
  git -C "$dir" submodule -q update --init --recursive
  if grep -qs 'filter=lfs' "$dir/.gitattributes"; then
    git -C "$dir" lfs pull
  fi
  echo "$name @ ${commit:0:8}"
done
