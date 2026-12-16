#!/usr/bin/env bash
set -euo pipefail
config_file="${1:-config/dev.yaml}"
namespace="$(yq -r '.application.namespace' "$config_file")"
timeout="$(yq -r '.timeouts.application_seconds' "$config_file")s"
kubectl -n "$namespace" wait --for=condition=Available deployment --all --timeout="$timeout"
endpoint=""
for _ in $(seq 1 60); do
  endpoint="$(kubectl -n "$namespace" get service ui -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || true)"
  [[ -n "$endpoint" ]] && break
  sleep 10
done
[[ -n "$endpoint" ]] || { echo "UI load balancer endpoint was not assigned" >&2; exit 1; }
curl --fail --show-error --silent --retry 12 --retry-delay 10 --retry-all-errors "http://$endpoint/" >/dev/null
echo "APPLICATION_URL=http://$endpoint"

