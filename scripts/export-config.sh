#!/usr/bin/env bash
set -euo pipefail
config_file="${1:?usage: export-config.sh CONFIG_FILE [GITHUB_ENV]}"
destination="${2:-/dev/stdout}"
command -v yq >/dev/null || { echo "yq v4 is required" >&2; exit 1; }

emit() { printf '%s=%s\n' "$1" "$2" >> "$destination"; }
emit PROJECT_NAME "$(yq -r '.project_name' "$config_file")"
emit ENVIRONMENT "$(yq -r '.environment' "$config_file")"
emit CONFIG_AWS_REGION "$(yq -r '.aws.region' "$config_file")"
emit CLUSTER_NAME "$(yq -r '.eks.cluster_name' "$config_file")"
emit APP_REPO "$(yq -r '.application.repository' "$config_file")"
emit APP_BRANCH "$(yq -r '.application.branch' "$config_file")"
emit APP_NAMESPACE "$(yq -r '.application.namespace' "$config_file")"
emit ARC_RUNNER_NAME "$(yq -r '.arc.runner_scale_set_name' "$config_file")"
emit ARC_CONTROLLER_NAMESPACE "$(yq -r '.arc.controller_namespace' "$config_file")"
emit ARC_RUNNER_NAMESPACE "$(yq -r '.arc.runner_namespace' "$config_file")"
emit ARC_CONTROLLER_VERSION "$(yq -r '.arc.controller_chart_version' "$config_file")"
emit ARC_RUNNER_VERSION "$(yq -r '.arc.runner_chart_version' "$config_file")"
emit STATE_PARAMETER "/$(yq -r '.project_name' "$config_file")-$(yq -r '.environment' "$config_file")/lifecycle/state"
emit LOCK_TABLE "$(yq -r '.project_name' "$config_file")-$(yq -r '.environment' "$config_file")-lifecycle-lock"

