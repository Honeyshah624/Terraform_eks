#!/usr/bin/env bash
set -euo pipefail
config_file="${1:-config/dev.yaml}"
controller_ns="$(yq -r '.arc.controller_namespace' "$config_file")"
runner_ns="$(yq -r '.arc.runner_namespace' "$config_file")"
runner_name="$(yq -r '.arc.runner_scale_set_name' "$config_file")"

helm uninstall "$runner_name" -n "$runner_ns" --wait --timeout 10m 2>/dev/null || true
kubectl -n "$runner_ns" wait --for=delete pod --all --timeout=5m 2>/dev/null || true
helm uninstall arc-controller -n "$controller_ns" --wait --timeout 10m 2>/dev/null || true
kubectl delete namespace "$runner_ns" "$controller_ns" --ignore-not-found --wait=true --timeout=10m
echo "ARC uninstalled"

