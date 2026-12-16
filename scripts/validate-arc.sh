#!/usr/bin/env bash
set -euo pipefail
config_file="${1:-config/dev.yaml}"
controller_ns="$(yq -r '.arc.controller_namespace' "$config_file")"
runner_ns="$(yq -r '.arc.runner_namespace' "$config_file")"
runner_name="$(yq -r '.arc.runner_scale_set_name' "$config_file")"
timeout="$(yq -r '.timeouts.arc_ready_seconds' "$config_file")s"

kubectl -n "$controller_ns" wait --for=condition=Available deployment --all --timeout="$timeout"
kubectl -n "$runner_ns" wait --for=condition=Ready pod -l actions.github.com/scale-set-name="$runner_name" --timeout="$timeout"
kubectl -n "$runner_ns" get autoscalingrunnerset "$runner_name" >/dev/null
kubectl -n "$runner_ns" get pods -o wide
echo "ARC controller, listener, and runner scale set are ready"

