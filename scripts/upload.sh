#!/usr/bin/env bash
# Usage: upload.sh [--dry-run] <component>...
# Signs work/out/<component>/*_source.changes with $SIGN_KEY via the host gpg-agent
# (passphrase prompt appears on the host) and uploads it to $PPA.
source "$(dirname "$0")/lib.sh"

dry_run=0
if [[ ${1:-} == --dry-run ]]; then dry_run=1; shift; fi
[[ $# -gt 0 ]] || die "name at least one component"

runtime_dir=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}

for name in "$@"; do
  changes=$(ls "$OUT/$name"/*_source.changes 2>/dev/null | head -1)
  [[ -n $changes ]] || die "no source package for $name; run build-source.sh first"

  dput_args=("$PPA" "$changes")
  [[ $dry_run -eq 1 ]] && dput_args=(--simulate "${dput_args[@]}")

  docker run --rm -it \
    --security-opt label=disable \
    --user "$(id -u):$(id -g)" \
    -e HOME="$HOME" \
    -v "$HOME/.gnupg:$HOME/.gnupg" -v "$runtime_dir:$runtime_dir" \
    -v "$WORK:$WORK" -w "$OUT/$name" \
    "$IMAGE" bash -euc '
      debsign --no-re-sign -k"$1" "$2"
      shift 2
      dput "$@"
    ' _ "$SIGN_KEY" "$changes" "${dput_args[@]}"
done
