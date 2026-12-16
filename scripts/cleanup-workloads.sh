#!/usr/bin/env bash
set -euo pipefail
config_file="${1:-config/dev.yaml}"
namespace="$(yq -r '.application.namespace' "$config_file")"
timeout="$(yq -r '.timeouts.cleanup_seconds' "$config_file")"

if ! kubectl get namespace "$namespace" >/dev/null 2>&1; then echo "Application namespace is already absent"; exit 0; fi
kubectl -n "$namespace" delete ingress --all --ignore-not-found --wait=true --timeout="${timeout}s"
kubectl -n "$namespace" get service -o json | jq -r '.items[] | select(.spec.type == "LoadBalancer") | .metadata.name' | while read -r service; do
  [[ -n "$service" ]] && kubectl -n "$namespace" delete service "$service" --wait=true --timeout="${timeout}s"
done
helm list -n "$namespace" -q | while read -r release; do [[ -n "$release" ]] && helm uninstall "$release" -n "$namespace" --wait --timeout 10m; done
kubectl delete namespace "$namespace" --wait=true --timeout="${timeout}s"
echo "Application workloads, load balancers, and disposable claims removed"

