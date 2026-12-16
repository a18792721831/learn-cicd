#!/usr/bin/env sh
# Usage: coverage-gate.sh <head-dir> [<base-dir>]
#
# Prints total coverage for head (and base, if given) and fails when head is
# lower than base. Each dir holds the coverage profiles of one commit, one
# file per matrix job. Without a base dir (push to main) it only reports.
#
# Writes a Markdown summary to $GITHUB_STEP_SUMMARY when that is set.
set -eu

here=$(dirname "$0")
head_dir=$1
base_dir=${2:-}

pct() { printf '%d.%02d%%' $(($1 / 100)) $(($1 % 100)); }

summary() {
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    printf '%s\n' "$1" >> "$GITHUB_STEP_SUMMARY"
  fi
}

# shellcheck disable=SC2046 # one argument per profile file is intended
head_bp=$(sh "$here/coverage-total.sh" $(find "$head_dir" -name '*.out' | sort))
echo "head coverage: $(pct "$head_bp")"
summary "### Total coverage"
summary ""
summary "| commit | coverage |"
summary "|---|---|"
summary "| head | $(pct "$head_bp") |"

if [ -z "$base_dir" ]; then
  echo "no base profiles; report only"
  exit 0
fi

# shellcheck disable=SC2046
base_bp=$(sh "$here/coverage-total.sh" $(find "$base_dir" -name '*.out' | sort))
echo "base coverage: $(pct "$base_bp")"
summary "| base | $(pct "$base_bp") |"

if [ "$head_bp" -lt "$base_bp" ]; then
  delta=$((base_bp - head_bp))
  echo "::error::Total coverage dropped from $(pct "$base_bp") to $(pct "$head_bp") (-$(pct "$delta"))."
  summary ""
  summary ":x: Total coverage dropped by $(pct "$delta")."
  exit 1
fi

echo "total coverage did not regress"
summary ""
summary ":white_check_mark: Total coverage did not regress."
