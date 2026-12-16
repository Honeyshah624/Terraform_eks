data "aws_caller_identity" "current" {}

data "terraform_remote_state" "persistent" {
  count   = var.network_persistent ? 1 : 0
  backend = "s3"
  config = {
    bucket       = var.state_bucket_name
    key          = var.persistent_state_key
    region       = var.aws_region
    encrypt      = true
    use_lockfile = true

  }
}

locals {
  name_prefix        = "${var.project_name}-${var.environment}"
  common_tags        = merge(var.extra_tags, { Project = var.project_name, Environment = var.environment, ManagedBy = "Terraform", Lifecycle = "ephemeral" })
  vpc_id             = var.network_persistent ? data.terraform_remote_state.persistent[0].outputs.vpc_id : var.create_vpc ? module.vpc[0].vpc_id : var.existing_vpc_id
  public_subnet_ids  = var.network_persistent ? data.terraform_remote_state.persistent[0].outputs.public_subnet_ids : var.create_vpc ? module.vpc[0].public_subnet_ids : var.existing_public_subnet_ids
  private_subnet_ids = var.network_persistent ? data.terraform_remote_state.persistent[0].outputs.private_subnet_ids : var.create_vpc ? module.vpc[0].private_subnet_ids : var.existing_private_subnet_ids
}

check "expected_account" {
  assert {
    condition     = data.aws_caller_identity.current.account_id == var.expected_account_id
    error_message = "Authenticated AWS account does not match expected_account_id."
  }
}

check "network_configuration" {
  assert {
    condition     = var.network_persistent ? var.state_bucket_name != null && var.persistent_state_key != null : var.create_vpc ? length(var.availability_zones) >= 2 && length(var.public_subnet_cidrs) == length(var.availability_zones) && length(var.private_subnet_cidrs) == length(var.availability_zones) : var.existing_vpc_id != null && length(var.existing_private_subnet_ids) >= 2
    error_message = "New VPCs need matching CIDRs for at least two AZs, existing VPCs need a VPC ID and at least two private subnet IDs."

  }
}

module "vpc" {
  count                = var.create_vpc && !var.network_persistent ? 1 : 0
  source               = "../../../modules/vpc"
  name                 = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  nat_gateway_mode     = var.nat_gateway_mode
  tags                 = local.common_tags
}

module "security" {
  source = "../../../modules/security"
  name   = local.name_prefix
  vpc_id = local.vpc_id
  tags   = local.common_tags
}

module "iam" {
  source                   = "../../../modules/iam"
  name_prefix              = local.name_prefix
  permissions_boundary_arn = var.iam_permissions_boundary_arn
  tags                     = local.common_tags
}

module "eks" {
  source                    = "../../../modules/eks"
  cluster_name              = var.cluster_name
  kubernetes_version        = var.kubernetes_version
  cluster_role_arn          = module.iam.cluster_role_arn
  node_role_arn             = module.iam.node_role_arn
  subnet_ids                = local.private_subnet_ids
  security_group_ids        = compact([module.security.cluster_security_group_id])
  encryption_kms_key_arn    = module.security.eks_secrets_kms_key_arn
  endpoint_public_access    = var.endpoint_public_access
  endpoint_private_access   = var.endpoint_private_access
  public_access_cidrs       = var.cluster_public_access_cidrs
  enabled_cluster_log_types = var.enabled_cluster_log_types
  node_pools                = var.auto_mode_node_pools
  deletion_protection       = var.deletion_protection
  tags                      = local.common_tags
  depends_on                = [module.iam]
}

module "eks_access" {
  source         = "../../../modules/eks-access"
  cluster_name   = module.eks.cluster_name
  access_entries = var.eks_access_entries
  tags           = local.common_tags
}
