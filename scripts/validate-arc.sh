#!/usr/bin/env bash
# Purpose: Confirm ARC is operational after Helm installation, rather than
# treating a successful Helm command as sufficient proof.
# Called by: .github/workflows/reusable-arc.yml immediately after install-arc.sh.
# Checks: controller availability, AutoScalingRunnerSet existence, listener pod
# creation/readiness, and visibility of pods in the runner namespace.
set -euo pipefail
config_file="${1:-config/dev.yaml}"
controller_ns="$(yq -r '.arc.controller_namespace' "$config_file")"
runner_ns="$(yq -r '.arc.runner_namespace' "$config_file")"
runner_name="$(yq -r '.arc.runner_scale_set_name' "$config_file")"
timeout_seconds="$(yq -r '.timeouts.arc_ready_seconds' "$config_file")"
timeout="${timeout_seconds}s"
listener_selector="app.kubernetes.io/component=runner-scale-set-listener,actions.github.com/scale-set-name=$runner_name"

kubectl -n "$controller_ns" wait --for=condition=Available deployment --all --timeout="$timeout"
kubectl -n "$runner_ns" get autoscalingrunnerset "$runner_name" >/dev/null
deadline=$((SECONDS + timeout_seconds))
until kubectl -n "$controller_ns" get pod -l "$listener_selector" -o name | grep -q .; do
  ((SECONDS < deadline)) || {
    echo "ARC listener pod was not created" >&2
    kubectl -n "$controller_ns" logs -l app.kubernetes.io/name=gha-runner-scale-set-controller --tail=100 >&2 || true
    exit 1
  }
  sleep 5
done
kubectl -n "$controller_ns" wait --for=condition=Ready pod -l "$listener_selector" --timeout="$timeout"
kubectl -n "$runner_ns" get pods -o wide
echo "ARC controller, listener, and runner scale set are ready"

