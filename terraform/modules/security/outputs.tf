output "cluster_security_group_id" { value = try(aws_security_group.cluster_additional[0].id, null) }
output "eks_secrets_kms_key_arn" { value = aws_kms_key.eks_secrets.arn }
