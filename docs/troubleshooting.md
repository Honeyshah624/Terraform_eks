# Troubleshooting

- **Lock already exists:** inspect the DynamoDB item. Do not delete a live lease. After the recorded `expires_at` and confirmation no lifecycle run is active, delete the item or wait for TTL processing.
- **State is `FAILED`:** inspect the failed job, fix the root cause, then rerun the same operation. Do not manually set `ONLINE` without ARC and application validation.
- **GitHub-hosted runner cannot reach EKS:** a run uses its discovered public `/32`. Rerun if its egress IP changed mid-run; do not permanently open the API unless an approved CIDR is configured.
- **ARC listener not ready:** verify the GitHub App installation, IDs, repository URL, private-key formatting, and Administration/Actions permissions. Inspect controller and listener logs without printing the Secret.
- **Runner pending:** inspect Auto Mode NodePool/NodeClaim events, subnet/NAT egress, service quotas, and runner CPU/memory requests.
- **Docker build fails:** ARC `dind` needs privileged sidecars. Confirm the official chart injected the dind container and the runner can reach ECR.
- **Application access denied:** verify the application access-key principal exactly matches `APP_AWS_PRINCIPAL_ARN`, then inspect the EKS access entry and namespace scope.
- **Load balancer will not delete:** keep Terraform destroy blocked until the Service/Ingress is gone and AWS finishes asynchronous deletion. Rerun cleanup; never delete unrelated ELBs.
- **Terraform lock remains:** confirm no active run, then use `terraform force-unlock` only with the exact lock ID and backend root.

