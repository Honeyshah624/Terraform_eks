# AWS permissions and key rotation

The persistent Terraform root creates two customer-managed policies but intentionally creates no IAM user or access key. The infrastructure policy permits the Terraform backend, lifecycle coordination, persistent repositories/policies, and EKS/VPC lifecycle actions. The application policy permits only identity checks, scoped ECR image operations, EKS discovery, and lifecycle-state reads. Kubernetes authorization is separately restricted by the EKS namespace-scoped access entry.

The first bootstrap identity must be pre-provisioned because it creates the backend and policies. In production, add organization-specific permission boundaries and SCPs, and split bootstrap from daily infrastructure permissions if your control model requires it. Review the generated JSON with `terraform output` before attaching it.

## Rotation

1. Create a second access key for the same least-privilege IAM user.
2. Update `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` together in the correct repository/environment.
3. Manually run a read-only identity/configuration check or a safe idempotent lifecycle operation.
4. Mark the old key inactive, observe one full lifecycle, then delete it.
5. Record owner, issue date, and next rotation date outside the repository.

Never put access keys in Terraform variables/state, ARC Helm values, Kubernetes Secrets, workflow logs, or committed files. AWS keys are injected only into authorized workflow steps. The GitHub App private key is stored separately and only its ARC authentication copy enters the cluster.

