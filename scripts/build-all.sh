#!/usr/bin/env bash
# Usage: build-all.sh [component...]
# fetch + patch + source package (parallel), then offline test builds (sequential).
# Continues past failures; summary in work/logs/summary.txt.
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

FIRST=(just cosmic-randr)
JOBS=${JOBS:-4}

names=("$@")
[[ ${#names[@]} -gt 0 ]] || mapfile -t names < <(component_names)
ordered=()
for n in "${FIRST[@]}"; do [[ " ${names[*]} " == *" $n "* ]] && ordered+=("$n"); done
for n in "${names[@]}"; do [[ " ${FIRST[*]} " == *" $n "* ]] || ordered+=("$n"); done

source_one() {
  local n=$1
  if scripts/fetch.sh "$n" && scripts/noble-patch.sh "$n" && scripts/build-source.sh "$n"; then
    echo "source ok   $n"
  else
    echo "source FAIL $n"
  fi
}
export -f source_one

summary=$LOGS/summary.txt
: > "$summary"

printf '%s\n' "${ordered[@]}" |
  xargs -P "$JOBS" -I{} bash -c 'source_one "$1" > "'"$LOGS"'/source-$1.log" 2>&1; tail -1 "'"$LOGS"'/source-$1.log"' _ {} |
  tee -a "$summary"

for n in "${ordered[@]}"; do
  grep -q "^source ok   $n\$" "$summary" || continue
  if scripts/test-build.sh "$n" > "$LOGS/test-$n.log" 2>&1; then
    echo "binary ok   $n ($(grep -o 'built in [0-9]*s' "$LOGS/test-$n.log"))"
  else
    echo "binary FAIL $n"
  fi | tee -a "$summary"
done

echo "--- summary"; sort "$summary"
