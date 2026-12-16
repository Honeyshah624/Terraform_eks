output "principal_arns" {
  value = { for k, v in aws_eks_access_entry.this : k => v.principal_arn }
}
