#!/usr/bin/env bash
set -euo pipefail
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
export RUNNER_OS=Linux GITHUB_ENV="$dir/env" SAFE_CHAIN_VERSION=test TMPDIR="$dir"
export INSTALLER_SHA256=$(printf '' | shasum -a 256 | cut -d' ' -f1)
awk '/^      run: \|/ { if (++n == 2) exit; next } n == 1 && /^        / {print substr($0,9)}' safe-chain/action.yml > "$dir/step"
curl() { touch "$TMPDIR/download"; }
export -f curl
for age in '1.5' ' 1' '-1' $'24\n' $'48\r\nother' ' ' ; do
  if MIN_AGE_HOURS="$age" bash "$dir/step"; then exit 1; fi
  [[ ! -e "$dir/download" && ! -e "$GITHUB_ENV" ]]
done
MIN_AGE_HOURS='' bash "$dir/step"
[[ -e "$dir/download" && ! -e "$GITHUB_ENV" ]]
for age in 0 48; do
  : > "$GITHUB_ENV"
  MIN_AGE_HOURS="$age" bash "$dir/step"
  printf 'SAFE_CHAIN_MINIMUM_PACKAGE_AGE_HOURS=%s\n' "$age" | cmp - "$GITHUB_ENV"
done
