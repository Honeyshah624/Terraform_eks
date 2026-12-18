#!/usr/bin/env bash
# Purpose: Dispatch a child GitHub Actions workflow through the GitHub API and
# keep the parent lifecycle workflow waiting for its final result.
# Called by: .github/workflows/eks-lifecycle.yml for arc-smoke.yml and
# retail-application.yml.
# Steps: send workflow_dispatch, locate the new run, poll it, and propagate any
# child failure/cancellation back to the parent workflow.
set -euo pipefail
repository="${1:?owner/repository required}"
workflow="${2:?workflow filename required}"
branch="${3:-main}"
environment="${4:-dev}"
source_repository="${5:-}"
source_ref="${6:-main}"
: "${GH_TOKEN:?GH_TOKEN is required}"
api="https://api.github.com/repos/$repository/actions/workflows/$workflow"
started="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

payload="$(jq -n --arg ref "$branch" --arg env "$environment" '{ref:$ref,inputs:{environment:$env}}')"
if [[ -n "$source_repository" ]]; then
  payload="$(jq --arg source "$source_repository" --arg source_ref "$source_ref" '.inputs.source_repository=$source | .inputs.source_ref=$source_ref' <<<"$payload")"
fi
curl --fail-with-body --silent --show-error -X POST \
  -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" "$api/dispatches" \
  -d "$payload"

run_id=""
for _ in $(seq 1 30); do
  run_id="$(curl --fail --silent -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' \
    "$api/runs?event=workflow_dispatch&branch=$branch&per_page=10" | jq -r --arg started "$started" '[.workflow_runs[] | select(.created_at >= $started)] | sort_by(.created_at) | last | .id // empty')"
  [[ -n "$run_id" ]] && break
  sleep 5
done
[[ -n "$run_id" ]] || { echo "Could not locate dispatched $workflow run" >&2; exit 1; }
echo "Monitoring https://github.com/$repository/actions/runs/$run_id"

# Allow long first-time Auto Mode application rollouts while keeping the
# lifecycle workflow synchronously tied to the dispatched child workflow.
for _ in $(seq 1 540); do
  result="$(curl --fail --silent -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' \
    "https://api.github.com/repos/$repository/actions/runs/$run_id" | jq -r '[.status,.conclusion // ""] | @tsv')"
  status="${result%%$'\t'*}"; conclusion="${result#*$'\t'}"
  if [[ "$status" == "completed" ]]; then
    [[ "$conclusion" == "success" ]] || { echo "$workflow completed with: $conclusion" >&2; exit 1; }
    echo "$workflow completed successfully"
    exit 0
  fi
  sleep 10
done
echo "$workflow did not complete before timeout" >&2
exit 1

