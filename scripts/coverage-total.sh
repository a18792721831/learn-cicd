#!/usr/bin/env sh
# Usage: coverage-total.sh <coverage.out>...
#
# Merges one or more Go coverage profiles and prints the statement coverage
# in basis points (1/100 of a percent), e.g. 6818 for 68.18%. Integers keep
# the regression comparison exact; no floating point in shell.
#
# A block counts as covered when any profile hit it, so the result is the
# union of all matrix runs, the same way Codecov merges uploads.
set -eu

[ "$#" -ge 1 ] || { echo "usage: $0 <coverage.out>..." >&2; exit 2; }

# Profile lines after the "mode:" header look like:
#   path/file.go:12.30,17.2 4 1
#   <block>               <statements> <hit count>
awk '
  FNR == 1 && /^mode:/ { next }
  NF == 3 {
    stmts[$1] = $2
    if ($3 > 0) hit[$1] = 1
  }
  END {
    total = 0; covered = 0
    for (b in stmts) {
      total += stmts[b]
      if (b in hit) covered += stmts[b]
    }
    if (total == 0) { print 0; exit }
    print int(covered * 10000 / total)
  }
' "$@"
