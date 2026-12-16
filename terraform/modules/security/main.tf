resource "aws_security_group" "cluster_additional" {
  count       = var.create_cluster_security_group ? 1 : 0
  name_prefix = "${var.name}-cluster-"
  description = "Additional EKS control-plane security group"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name}-cluster-additional" })
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_egress_rule" "this" {
  for_each          = var.create_cluster_security_group ? var.egress_rules : {}
  security_group_id = aws_security_group.cluster_additional[0].id
  ip_protocol       = each.value.protocol
  from_port         = each.value.protocol == "-1" ? null : each.value.from_port
  to_port           = each.value.protocol == "-1" ? null : each.value.to_port
  cidr_ipv4         = try(each.value.cidr_blocks[0], null)
  cidr_ipv6         = try(each.value.ipv6_cidr_blocks[0], null)
  tags              = var.tags
}

resource "aws_kms_key" "eks_secrets" {
  description             = "EKS secret encryption for ${var.name}"
  deletion_window_in_days = 7
  enable_key_rotation     = true
  tags                    = var.tags
}

resource "aws_kms_alias" "eks_secrets" {
  name          = "alias/${var.name}-eks-secrets"
  target_key_id = aws_kms_key.eks_secrets.key_id
}
