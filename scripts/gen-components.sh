#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

epoch=$WORK/cosmic-epoch
rm -rf "$epoch"
git -c advice.detachedHead=false clone -q --depth 1 --branch "$EPOCH_TAG" https://github.com/pop-os/cosmic-epoch.git "$epoch"

git -C "$epoch" ls-tree HEAD | awk '$2 == "commit" { print $4 "\t" $3 }' | sort |
while IFS=$'\t' read -r path commit; do
  key=$(git -C "$epoch" config -f .gitmodules --get-regexp '^submodule\..*\.path$' |
        awk -v p="$path" '$2 == p { sub(/\.path$/, "", $1); print $1 }')
  url=$(git -C "$epoch" config -f .gitmodules --get "$key.url")
  url=${url%/}
  url=${url%.git}
  printf '%s\t%s\t%s\n' "$path" "$url" "$commit"
done > "$COMPONENTS"

echo "wrote $(wc -l < "$COMPONENTS") components for $EPOCH_TAG to $COMPONENTS"
