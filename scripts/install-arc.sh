#!/usr/bin/env bash
# Purpose: Install GitHub Actions Runner Controller (ARC) and its ephemeral runner
# scale set into EKS by using pinned Helm charts and GitHub App credentials.
# Called by: .github/workflows/reusable-arc.yml for operation=install.
# Steps:
# 1. Validate GitHub App credentials and required CLI tools.
# 2. Create arc-systems, arc-runners, and the application namespace.
# 3. Install the ARC controller Helm chart.
# 4. Create a Kubernetes Secret containing the GitHub App credentials.
# 5. Install the runner scale-set Helm chart connected to this repository.
# 6. Apply min/max runners and CPU/memory settings from config/<env>.yaml.
# The temporary private-key file is securely removed when the script exits.
set -euo pipefail
config_file="${1:-config/dev.yaml}"
: "${GH_APP_ID:?GH_APP_ID is required}"
: "${GH_APP_INSTALLATION_ID:?GH_APP_INSTALLATION_ID is required}"
: "${GH_APP_PRIVATE_KEY:?GH_APP_PRIVATE_KEY is required}"

for tool in helm kubectl yq; do command -v "$tool" >/dev/null || { echo "$tool is required" >&2; exit 1; }; done
controller_ns="$(yq -r '.arc.controller_namespace' "$config_file")"
runner_ns="$(yq -r '.arc.runner_namespace' "$config_file")"
runner_name="$(yq -r '.arc.runner_scale_set_name' "$config_file")"
: "${ARC_GITHUB_CONFIG_URL:?ARC_GITHUB_CONFIG_URL is required}"
application_ns="$(yq -r '.application.namespace' "$config_file")"
controller_version="$(yq -r '.arc.controller_chart_version' "$config_file")"
runner_version="$(yq -r '.arc.runner_chart_version' "$config_file")"
secret_name="arc-github-app"

key_file="$(mktemp)"
trap 'shred -u "$key_file" 2>/dev/null || rm -f "$key_file"' EXIT
printf '%s\n' "$GH_APP_PRIVATE_KEY" > "$key_file"
chmod 600 "$key_file"

kubectl create namespace "$controller_ns" --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace "$runner_ns" --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace "$application_ns" --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install arc-controller \
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller \
  --namespace "$controller_ns" --version "$controller_version" \
  --values helm/arc/controller-values.yaml --wait --timeout 10m --atomic

kubectl -n "$runner_ns" create secret generic "$secret_name" \
  --from-literal=github_app_id="$GH_APP_ID" \
  --from-literal=github_app_installation_id="$GH_APP_INSTALLATION_ID" \
  --from-file=github_app_private_key="$key_file" \
  --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install "$runner_name" \
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set \
  --namespace "$runner_ns" --version "$runner_version" \
  --values helm/arc/runner-values.yaml \
  --set-string githubConfigUrl="$ARC_GITHUB_CONFIG_URL" \
  --set-string githubConfigSecret="$secret_name" \
  --set-string runnerScaleSetName="$runner_name" \
  --set-string controllerServiceAccount.name=arc-controller-gha-rs-controller \
  --set-string controllerServiceAccount.namespace="$controller_ns" \
  --set minRunners="$(yq -r '.arc.min_runners' "$config_file")" \
  --set maxRunners="$(yq -r '.arc.max_runners' "$config_file")" \
  --set-string template.spec.containers[0].resources.requests.cpu="$(yq -r '.arc.runner_cpu_request' "$config_file")" \
  --set-string template.spec.containers[0].resources.requests.memory="$(yq -r '.arc.runner_memory_request' "$config_file")" \
  --set-string template.spec.containers[0].resources.limits.cpu="$(yq -r '.arc.runner_cpu_limit' "$config_file")" \
  --set-string template.spec.containers[0].resources.limits.memory="$(yq -r '.arc.runner_memory_limit' "$config_file")" \
  --wait --timeout 10m --atomic

echo "ARC runner scale set installed: $runner_name"

