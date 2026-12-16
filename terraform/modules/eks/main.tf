resource "aws_eks_cluster" "this" {
  name                          = var.cluster_name
  version                       = var.kubernetes_version
  role_arn                      = var.cluster_role_arn
  bootstrap_self_managed_addons = false
  deletion_protection           = var.deletion_protection
  enabled_cluster_log_types     = var.enabled_cluster_log_types

  encryption_config {
    provider { key_arn = var.encryption_kms_key_arn }
    resources = ["secrets"]
  }

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = var.bootstrap_cluster_creator_admin_permissions

  }

  compute_config {
    enabled       = true
    node_pools    = var.node_pools
    node_role_arn = var.node_role_arn

  }

  kubernetes_network_config {
    elastic_load_balancing {
      enabled = true
    }

  }

  storage_config {
    block_storage {
      enabled = true
    }
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    security_group_ids      = var.security_group_ids
    endpoint_private_access = var.endpoint_private_access
    #trivy:ignore:AWS-0040 -- GitHub-hosted orchestration requires this endpoint; the workflow restricts it to the runner /32.
    endpoint_public_access = var.endpoint_public_access
    public_access_cidrs    = var.endpoint_public_access ? var.public_access_cidrs : null

  }

  tags = var.tags

  lifecycle {
    # The ARC lifecycle workflow rotates this allowlist to the current
    # GitHub-hosted runner /32 before using kubectl. Terraform sets the
    # initial value at creation but must not fight those runtime rotations.
    ignore_changes = [vpc_config[0].public_access_cidrs]

    precondition {
      condition     = var.endpoint_public_access || var.endpoint_private_access
      error_message = "At least one EKS endpoint access mode must be enabled."

    }

  }
}
