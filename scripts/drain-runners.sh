#!/usr/bin/env bash
# Purpose: Stop ARC from accepting new work and safely drain active ephemeral
# runner pods before ARC or EKS is removed.
# Called by: .github/workflows/reusable-arc.yml during ARC uninstall.
# Steps: scale the runner set to zero, wait for active jobs, cancel only scoped
# application workflows after timeout, then remove any runner pods still stuck.
set -euo pipefail
config_file="${1:-config/dev.yaml}"
runner_ns="$(yq -r '.arc.runner_namespace' "$config_file")"
runner_name="$(yq -r '.arc.runner_scale_set_name' "$config_file")"
timeout="$(yq -r '.timeouts.drain_seconds' "$config_file")"
: "${GH_TOKEN:?GH_TOKEN is required to cancel timed-out application runs}"
: "${GH_REPOSITORY:?GH_REPOSITORY is required}"

active_runners() {
  kubectl -n "$runner_ns" get ephemeralrunners.actions.github.com -o json 2>/dev/null \
    | jq '[.items[] | select(.status.phase == "Running" or .status.phase == "Pending")] | length' || echo 0
}

cancel_application_runs() {
  local workflow status run_id
  for workflow in arc-smoke.yml retail-application.yml; do
    for status in queued in_progress; do
      while read -r run_id; do
        [[ -n "$run_id" ]] || continue
        echo "Cancelling timed-out application run: $run_id ($workflow)"
        curl --fail-with-body --silent --show-error -X POST \
          -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" \
          -H "X-GitHub-Api-Version: 2022-11-28" \
          "https://api.github.com/repos/$GH_REPOSITORY/actions/runs/$run_id/cancel" >/dev/null
      done < <(curl --fail --silent --show-error \
        -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" \
        -H "X-GitHub-Api-Version: 2022-11-28" \
        "https://api.github.com/repos/$GH_REPOSITORY/actions/workflows/$workflow/runs?status=$status&per_page=100" \
        | jq -r '.workflow_runs[].id')
    done
  done
}

helm upgrade "$runner_name" \
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set \
  --namespace "$runner_ns" --version "$(yq -r '.arc.runner_chart_version' "$config_file")" \
  --reuse-values --set minRunners=0 --set maxRunners=0 --wait --timeout 10m

deadline="$(( $(date +%s) + timeout ))"
while (( $(date +%s) < deadline )); do
  active="$(active_runners)"
  [[ "$active" == "0" ]] && { echo "ARC runners drained"; exit 0; }
  echo "Waiting for $active active runner(s)"
  sleep 15
done

echo "Runner drain timed out; cancelling scoped application workflow runs" >&2
cancel_application_runs
cancel_deadline="$(( $(date +%s) + 120 ))"
while (( $(date +%s) < cancel_deadline )); do
  active="$(active_runners)"
  [[ "$active" == "0" ]] && { echo "ARC runners stopped after workflow cancellation"; exit 0; }
  sleep 10
done

echo "Removing $active runner pod(s) that did not stop after cancellation" >&2
kubectl -n "$runner_ns" delete pod -l "actions.github.com/scale-set-name=$runner_name" \
  --ignore-not-found --wait=true --timeout=3m

