#!/usr/bin/env bash
# Purpose: Persist the environment lifecycle state in AWS Systems Manager
# Parameter Store for safety checks and operational visibility.
# Called by: .github/workflows/eks-lifecycle.yml throughout create/destroy.
# Allowed states: OFFLINE, PROVISIONING, ARC_READY, DEPLOYING, ONLINE,
# DESTROYING, and FAILED.
set -euo pipefail
parameter="${1:?parameter name required}"
state="${2:?state required}"
case "$state" in OFFLINE|PROVISIONING|ARC_READY|DEPLOYING|ONLINE|DESTROYING|FAILED) ;; *) echo "Invalid lifecycle state: $state" >&2; exit 2;; esac
aws ssm put-parameter --name "$parameter" --type String --value "$state" --overwrite >/dev/null
echo "Lifecycle state: $state"

