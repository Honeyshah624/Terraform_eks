#!/usr/bin/env bash
# Purpose: Remove ARC in dependency-safe order after runner jobs and application
# workloads have been drained.
# Called by: .github/workflows/reusable-arc.yml for operation=uninstall.
# Steps: uninstall runner scale set, wait for runner pods, uninstall controller,
# then delete arc-runners and arc-systems namespaces. Missing resources are safe.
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

