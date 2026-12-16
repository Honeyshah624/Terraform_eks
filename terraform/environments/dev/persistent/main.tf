data "aws_caller_identity" "current" {}
data "aws_s3_bucket" "state" {
  bucket = var.state_bucket_name
}

locals {
  name_prefix  = "${var.project_name}-${var.environment}"
  common_tags  = merge(var.extra_tags, { Project = var.project_name, Environment = var.environment, ManagedBy = "Terraform", Lifecycle = "persistent" })
  repositories = toset([for component in var.application_components : "${var.project_name}-${component}"])
}

check "expected_account" {
  assert {
    condition     = data.aws_caller_identity.current.account_id == var.expected_account_id
    error_message = "Authenticated AWS account does not match expected_account_id."
  }
}

module "ecr" {
  source             = "../../../modules/ecr"
  repository_names   = local.repositories
  tagged_image_count = var.ecr_tagged_image_count
  tags               = local.common_tags
}

module "vpc" {
  count                = var.network_persistent ? 1 : 0
  source               = "../../../modules/vpc"
  name                 = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  nat_gateway_mode     = var.nat_gateway_mode
  tags                 = merge(local.common_tags, { Lifecycle = "persistent" })
}

module "lifecycle" {
  source      = "../../../modules/lifecycle-state"
  name_prefix = local.name_prefix
  tags        = local.common_tags
}

module "automation_iam" {
  source              = "../../../modules/automation-iam"
  name_prefix         = local.name_prefix
  ecr_repository_arns = values(module.ecr.repository_arns)
  state_bucket_arn    = data.aws_s3_bucket.state.arn
  state_parameter_arn = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${module.lifecycle.state_parameter_name}"
  lock_table_arn      = module.lifecycle.lock_table_arn
  tags                = local.common_tags
}
