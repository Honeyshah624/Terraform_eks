#!/usr/bin/env bash
# Purpose: Convert config/<environment>.yaml into the JSON variables consumed by
# the persistent or ephemeral Terraform root.
# Called by: .github/workflows/reusable-terraform.yml and static acceptance tests.
# Persistent mode supplies ECR/lifecycle/network inputs; ephemeral mode supplies
# EKS, VPC, endpoint CIDRs, access entries, and the current runner public CIDR.
set -euo pipefail
config_file="${1:?config required}"
root="${2:?persistent or ephemeral required}"
output="${3:?output path required}"
: "${AWS_ACCOUNT_ID:?AWS_ACCOUNT_ID is required}"
: "${TF_STATE_BUCKET:?TF_STATE_BUCKET is required}"

base="$(yq -o=json '{"aws_region": .aws.region, "project_name": .project_name, "environment": .environment, "extra_tags": .tags}' "$config_file")"
case "$root" in
  persistent)
    jq -n --argjson base "$base" --arg account "$AWS_ACCOUNT_ID" --arg bucket "$TF_STATE_BUCKET" \
      --argjson components "$(yq -o=json '.application.components' "$config_file")" \
      --argjson network "$(yq -o=json '{"network_persistent":.network.persistent,"vpc_cidr":.network.vpc_cidr,"availability_zones":.network.availability_zones,"public_subnet_cidrs":.network.public_subnet_cidrs,"private_subnet_cidrs":.network.private_subnet_cidrs,"nat_gateway_mode":.network.nat_gateway_mode}' "$config_file")" \
      '$base + $network + {expected_account_id:$account,state_bucket_name:$bucket,application_components:$components}' > "$output"
    ;;
  ephemeral)
    : "${INFRA_AWS_PRINCIPAL_ARN:?INFRA_AWS_PRINCIPAL_ARN is required}"
    app_entry='{}'
    if [[ -n "${APP_AWS_PRINCIPAL_ARN:-}" ]]; then
      app_entry="$(jq -n --arg arn "$APP_AWS_PRINCIPAL_ARN" --arg ns "$(yq -r '.application.namespace' "$config_file")" '{application:{principal_arn:$arn,policy_arn:"arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminPolicy",scope_type:"namespace",namespaces:[$ns]}}')"
    fi
    access_entries="$(jq -n --arg arn "$INFRA_AWS_PRINCIPAL_ARN" --argjson app "$app_entry" '{infrastructure:{principal_arn:$arn}} + $app')"
    public_cidrs="$(yq -o=json '.eks.public_access_cidrs // []' "$config_file")"
    if [[ "$(yq -r '.eks.endpoint_public_access' "$config_file")" == "true" ]]; then
      runner_cidr="${RUNNER_PUBLIC_CIDR:?RUNNER_PUBLIC_CIDR is required when public endpoint access is enabled}"
      # Keep permanent configured CIDRs and add the current GitHub-hosted
      # runner. `unique` also prevents duplicate entries.
      public_cidrs="$(jq -cn --argjson configured "$public_cidrs" --arg runner "$runner_cidr" \
        '$configured + [$runner] | unique')"
    fi
    ephemeral="$(yq -o=json '{
      "cluster_name":.eks.cluster_name,"kubernetes_version":.eks.kubernetes_version,
      "create_vpc":.network.create_vpc,"network_persistent":.network.persistent,"existing_vpc_id":.network.existing_vpc_id,
      "existing_public_subnet_ids":.network.existing_public_subnet_ids,"existing_private_subnet_ids":.network.existing_private_subnet_ids,
      "vpc_cidr":.network.vpc_cidr,"availability_zones":.network.availability_zones,
      "public_subnet_cidrs":.network.public_subnet_cidrs,"private_subnet_cidrs":.network.private_subnet_cidrs,
      "nat_gateway_mode":.network.nat_gateway_mode,"endpoint_public_access":.eks.endpoint_public_access,
      "endpoint_private_access":.eks.endpoint_private_access,"enabled_cluster_log_types":.eks.control_plane_logs,
      "auto_mode_node_pools":.eks.node_pools}' "$config_file")"
    jq -n --argjson base "$base" --argjson values "$ephemeral" --argjson cidrs "$public_cidrs" \
      --argjson access "$access_entries" --arg account "$AWS_ACCOUNT_ID" \
      --arg bucket "$TF_STATE_BUCKET" --arg persistent_key "$(yq -r '.terraform.persistent_state_key' "$config_file")" \
      '$base + $values + {expected_account_id:$account,cluster_public_access_cidrs:$cidrs,eks_access_entries:$access,state_bucket_name:$bucket,persistent_state_key:$persistent_key}' > "$output"
    ;;
  *) echo "Unknown root: $root" >&2; exit 2 ;;
esac

