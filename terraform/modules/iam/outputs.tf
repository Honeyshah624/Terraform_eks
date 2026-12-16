output "cluster_role_arn" {
  value = aws_iam_role.cluster.arn
}
output "cluster_role_name" {
  value = aws_iam_role.cluster.name
}
output "node_role_arn" {
  value = aws_iam_role.node.arn
}
output "node_role_name" {
  value = aws_iam_role.node.name
}
output "cluster_policy_attachment_ids" {
  value = [for v in aws_iam_role_policy_attachment.cluster : v.id]
}
output "node_policy_attachment_ids" {
  value = [for v in aws_iam_role_policy_attachment.node : v.id]
}
