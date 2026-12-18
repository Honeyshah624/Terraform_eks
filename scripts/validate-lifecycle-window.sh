#!/usr/bin/env bash
# Purpose: Reject scheduled create/destroy jobs that GitHub starts outside the
# approved IST safety window.
# Called by: .github/workflows/eks-lifecycle.yml for scheduled events and by
# tests/integration/static-acceptance.sh for boundary tests.
# This prevents a severely delayed destroy from deleting an active daytime
# environment and prevents create from overlapping the overnight destroy window.
set -euo pipefail

operation="${1:?operation is required}"
time="${2:-$(TZ=Asia/Kolkata date +%H%M)}"

[[ "$time" =~ ^[0-2][0-9][0-5][0-9]$ ]] || {
  echo "Invalid IST time: $time" >&2
  exit 2
}

hour="${time:0:2}"
minute="${time:2:2}"
(( 10#$hour <= 23 )) || {
  echo "Invalid IST time: $time" >&2
  exit 2
}

minutes=$((10#$hour * 60 + 10#$minute))
case "$operation" in
  create)
    # The create window starts only after the overnight destroy window closes.
    (( minutes >= 450 && minutes <= 780 )) || {
      echo "Delayed create rejected outside 07:30-13:00 IST" >&2
      exit 1
    }
    ;;
  destroy)
    # GitHub scheduled jobs can start late. Permit the previous evening's
    # destroy through 07:29 IST, immediately before the create window.
    (( minutes >= 1230 || minutes <= 449 )) || {
      echo "Delayed destroy rejected outside 20:30-07:29 IST" >&2
      exit 1
    }
    ;;
  *)
    echo "Invalid lifecycle operation: $operation" >&2
    exit 2
    ;;
esac
