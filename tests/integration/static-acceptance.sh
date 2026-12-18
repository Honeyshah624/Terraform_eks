#!/usr/bin/env bash
set -euo pipefail

fail() { echo "Acceptance check failed: $*" >&2; exit 1; }
command -v yq >/dev/null || fail "yq v4 is required"

if grep -Fq '# Mode: scheduler-diagnostic' .github/workflows/eks-lifecycle.yml; then
  grep -Fq '*/5 17-18 18 12 *' .github/workflows/eks-lifecycle.yml || fail "diagnostic cron missing"
  grep -Fq 'timezone: "Asia/Kolkata"' .github/workflows/eks-lifecycle.yml || fail "diagnostic timezone missing"
  # GitHub expression must be matched literally.
  # shellcheck disable=SC2016
  grep -Fq 'EVENT_SCHEDULE: ${{ github.event.schedule }}' .github/workflows/eks-lifecycle.yml || fail "schedule event output missing"
  grep -Fq 'Current UTC time:' .github/workflows/eks-lifecycle.yml || fail "UTC diagnostic missing"
  grep -Fq 'Current IST time:' .github/workflows/eks-lifecycle.yml || fail "IST diagnostic missing"
  bash -n scripts/*.sh
  terraform fmt -check -recursive
  echo "Scheduler diagnostic acceptance checks passed"
  exit 0
fi

grep -Fq '*/5 8 * * 1-5' .github/workflows/eks-lifecycle.yml || fail "create retry-window cron missing"
grep -Fq '*/5 21 * * 1-5' .github/workflows/eks-lifecycle.yml || fail "destroy retry-window cron missing"
timezone_count="$(grep -Fc 'timezone: "Asia/Kolkata"' .github/workflows/eks-lifecycle.yml)"
(( timezone_count >= 2 )) || fail "IST schedule timezone missing"
if grep -Fq '5,10,15,20 10 18 12' .github/workflows/eks-lifecycle.yml; then fail "temporary demo cron remains"; fi
if grep -Fq 'SCHEDULE_DATE_IST' .github/workflows/eks-lifecycle.yml; then fail "temporary one-day date guard remains"; fi
grep -Fq 'workflow_dispatch:' .github/workflows/eks-lifecycle.yml || fail "manual lifecycle dispatch missing"
grep -Fq 'previous destroy is not confirmed' .github/workflows/eks-lifecycle.yml || fail "scheduled create destroy prerequisite missing"
grep -Fq 'Scheduled create skipped: environment is already ONLINE' .github/workflows/eks-lifecycle.yml || fail "idempotent create skip missing"
grep -Fq 'Scheduled destroy skipped: environment is already OFFLINE' .github/workflows/eks-lifecycle.yml || fail "idempotent destroy skip missing"
# GitHub expression must be matched literally.
# shellcheck disable=SC2016
grep -Fq 'execute: ${{ steps.guard.outputs.execute }}' .github/workflows/eks-lifecycle.yml || fail "guard execute output missing"
grep -Fq "needs.guard.outputs.execute == 'true'" .github/workflows/eks-lifecycle.yml || fail "lifecycle jobs are not execution-gated"
grep -Fq 'use_lockfile=true' .github/workflows/reusable-terraform.yml || fail "native S3 lockfile missing"
grep -Fq 'bootstrap_self_managed_addons = false' terraform/modules/eks/main.tf || fail "EKS Auto Mode addon setting missing"
grep -Fq 'compute_config' terraform/modules/eks/main.tf || fail "Auto Mode compute missing"
grep -Fq 'block_storage' terraform/modules/eks/main.tf || fail "Auto Mode storage missing"
grep -Fq 'elastic_load_balancing' terraform/modules/eks/main.tf || fail "Auto Mode load balancing missing"
grep -Fq 'min_runners: 0' config/dev.yaml || fail "zero-idle ARC setting missing"
grep -Fq 'repository: aws-containers/retail-store-sample-app' config/dev.yaml || fail "official AWS sample source missing"
# GitHub expression must be matched literally.
# shellcheck disable=SC2016
grep -Fq 'runs-on: ${{ vars.ARC_RUNNER_NAME }}' .github/workflows/retail-application.yml || fail "application is not assigned to ARC"
# GitHub expression must be matched literally.
# shellcheck disable=SC2016
grep -Fq 'repository: ${{ inputs.source_repository }}' .github/workflows/retail-application.yml || fail "upstream application checkout missing"

if rg -n 'id-token:|role-to-assume:|aws_iam_openid_connect_provider' . --glob '!tests/integration/static-acceptance.sh'; then
  fail "OIDC configuration is forbidden"
fi
if rg -n 'AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|BEGIN (RSA )?PRIVATE KEY' . --glob '!docs/**'; then
  fail "credential-like material found"
fi

acceptance_tmp="$(mktemp -d)"
trap 'rm -rf "$acceptance_tmp"' EXIT
AWS_ACCOUNT_ID=123456789012 TF_STATE_BUCKET=acceptance-state-bucket \
  scripts/generate-tfvars.sh config/dev.yaml persistent "$acceptance_tmp/persistent.json"
AWS_ACCOUNT_ID=123456789012 TF_STATE_BUCKET=acceptance-state-bucket \
  INFRA_AWS_PRINCIPAL_ARN=arn:aws:iam::123456789012:user/infra \
  APP_AWS_PRINCIPAL_ARN=arn:aws:iam::123456789012:user/app \
  RUNNER_PUBLIC_CIDR=203.0.113.10/32 \
  scripts/generate-tfvars.sh config/dev.yaml ephemeral "$acceptance_tmp/ephemeral.json"
jq -e '
  (.cluster_public_access_cidrs | length) == 4 and
  (.cluster_public_access_cidrs | index("182.76.141.104/29")) != null and
  (.cluster_public_access_cidrs | index("115.112.142.32/29")) != null and
  (.cluster_public_access_cidrs | index("14.97.73.248/29")) != null and
  (.cluster_public_access_cidrs | index("203.0.113.10/32")) != null and
  .eks_access_entries.application.namespaces == ["retail-store"]
' \
  "$acceptance_tmp/ephemeral.json" >/dev/null || fail "generated ephemeral variables are invalid"

for time in 2030 2359 0000 0413 0729; do
  scripts/validate-lifecycle-window.sh destroy "$time" || fail "destroy window rejected $time IST"
done
for time in 0730 0800 1020 1215 1300; do
  scripts/validate-lifecycle-window.sh create "$time" || fail "create window rejected $time IST"
done
if scripts/validate-lifecycle-window.sh destroy 0730 >/dev/null 2>&1; then fail "destroy overlaps create window"; fi
if scripts/validate-lifecycle-window.sh create 0729 >/dev/null 2>&1; then fail "create overlaps destroy window"; fi
if scripts/validate-lifecycle-window.sh create 1301 >/dev/null 2>&1; then fail "create exceeds allowed window"; fi

bash -n scripts/*.sh
terraform fmt -check -recursive
echo "Static acceptance checks passed"

