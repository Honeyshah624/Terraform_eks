#!/usr/bin/env bash
# Purpose: Wait until no EKS control-plane update is in progress before another
# endpoint or cluster configuration update is attempted.
# Called by: .github/workflows/reusable-arc.yml before and after updating the
# public endpoint CIDR allow-list.
# This prevents EKS ResourceInUseException/HTTP 409 failures.
set -euo pipefail

cluster_name="${1:?cluster name is required}"
timeout_seconds="${2:-900}"
deadline=$((SECONDS + timeout_seconds))

while true; do
  update_in_progress=false
  update_ids="$(aws eks list-updates --name "$cluster_name" --query 'updateIds' --output text)"
  for update_id in $update_ids; do
    status="$(aws eks describe-update --name "$cluster_name" --update-id "$update_id" --query 'update.status' --output text)"
    if [[ "$status" == "InProgress" ]]; then
      update_in_progress=true
      break
    fi
  done

  if [[ "$update_in_progress" == false ]]; then
    echo "No EKS updates are in progress for $cluster_name"
    exit 0
  fi

  ((SECONDS < deadline)) || {
    echo "Timed out waiting for EKS updates on $cluster_name" >&2
    exit 1
  }
  echo "Waiting for the current EKS update on $cluster_name"
  sleep 10
done
