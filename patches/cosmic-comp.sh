#!/usr/bin/env bash
# Upstream fixes not yet in an epoch release; drop each once components.tsv pins a commit that contains it.
# 0001: pop-os/cosmic-comp#3140 (b3de54d), monitors wake right after DPMS off with 2+ outputs (#2428).
set -euo pipefail

for p in "$(dirname "$0")"/cosmic-comp/*.patch; do
  git apply "$p"
done
