#!/usr/bin/env bash
# Usage: noble-patch.sh <component>...
# Resets tracked files to upstream and applies the noble adaptations,
# plus patches/<component>.sh when present.
source "$(dirname "$0")/lib.sh"
ensure_in_builder "$@"

patch_control() {
  RUST_VERSION=$RUST_VERSION JUST_MIN_VERSION=$JUST_MIN_VERSION perl -0pi -e '
    s{^(Build-Depends:)(.*?)(?=^\S|\z)}{
      my ($field, $body) = ($1, $2);
      my @deps = grep { length } map { s/^\s+|\s+$//gr } split /,/, $body;
      my $n = @deps;
      @deps = grep { !/^(rustc|cargo|rust-all)\b/ } @deps;
      push @deps, "cargo-$ENV{RUST_VERSION}", "rustc-$ENV{RUST_VERSION}" if @deps < $n;
      s/^just\b.*/just (>= $ENV{JUST_MIN_VERSION})/ for @deps;
      "$field\n " . join(",\n ", @deps) . "\n"
    }mse;
  ' debian/control
}

patch_rules() {
  sed -i \
    -e 's/\bischroot\b/test -e vendor.tar/g' \
    -e 's/ --features pop-os//g' \
    debian/rules
  sed -i "1a export PATH := /usr/lib/rust-${RUST_VERSION}/bin:\$(PATH)" debian/rules
}

patch_changelog() {
  local name=$1 version source
  version=$(package_version "$name")
  source=$(dpkg-parsechangelog -S Source)
  DEBFULLNAME=$MAINTAINER_NAME DEBEMAIL=$MAINTAINER_EMAIL \
    dch --package "$source" --newversion "$version" --distribution "$DIST" \
        --force-distribution --force-bad-version \
        "Build COSMIC $EPOCH_TAG for Ubuntu $DIST ($(component_field "$name" 2)@$(component_field "$name" 3))."
}

patch_one() {
  local name=$1 dir=$SRC/$1
  [[ -d $dir/debian ]] || { echo "skip $name: no debian/"; return 0; }
  if [[ -d $dir/.git ]]; then
    git -C "$dir" checkout -q -- .
  elif [[ $(component_field "$name" 2) == local ]]; then
    rm -rf "$dir" && cp -a "$ROOT/packages/$name" "$dir"
  fi
  (
    cd "$dir"
    patch_control
    patch_rules
    if [[ -x $ROOT/patches/$name.sh ]]; then "$ROOT/patches/$name.sh"; fi
    patch_changelog "$name"
  )
  echo "patched $name -> $(package_version "$name")"
}

names=("$@")
[[ ${#names[@]} -gt 0 ]] || mapfile -t names < <(component_names)
for name in "${names[@]}"; do
  patch_one "$name"
done
