#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
case "${1:-}" in
  metadata) command=(ruby scripts/verify-action.rb) ;;
  *) printf 'Usage: bash scripts/verify.sh metadata [expected-sha]\n' >&2; exit 2 ;;
esac

head=$(git rev-parse HEAD)
expected=${2:-}
initial_status=$(git --no-optional-locks status --porcelain --untracked-files=normal)
if [[ -n "$expected" && ( "$expected" != "$head" || -n "$initial_status" ) ]]; then
  printf 'Expected a clean checkout at %s (HEAD %s).\n' "$expected" "$head" >&2
  exit 2
fi

result=0
"${command[@]}" || result=$?
if [[ "$head" != "$(git rev-parse HEAD)" || "$initial_status" != "$(git --no-optional-locks status --porcelain --untracked-files=normal)" ]]; then
  printf 'The checkout changed during verification. Run the check again.\n' >&2
  result=2
fi

report() {
  local quoted_command
  printf -v quoted_command '%q ' "${command[@]}"
  printf '### Verification\n\n- SHA: `%s`\n- Command: `%s`\n- Exit code: %s\n' "$head" "${quoted_command% }" "$result"
  if [[ -n "$initial_status" ]]; then
    printf '%s\n' '- Checkout contains uncommitted changes.'
  fi
}

report
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  report >> "$GITHUB_STEP_SUMMARY"
fi
exit "$result"
