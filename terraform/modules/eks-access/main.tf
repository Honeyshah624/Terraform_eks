resource "aws_eks_access_entry" "this" {
  for_each      = var.access_entries
  cluster_name  = var.cluster_name
  principal_arn = each.value.principal_arn
  type          = each.value.type
  user_name     = each.value.user_name
  tags          = var.tags
}

resource "aws_eks_access_policy_association" "this" {
  for_each      = var.access_entries
  cluster_name  = var.cluster_name
  principal_arn = aws_eks_access_entry.this[each.key].principal_arn
  policy_arn    = each.value.policy_arn
  access_scope {
    type       = each.value.scope_type
    namespaces = each.value.scope_type == "namespace" ? each.value.namespaces : null

  }
}
