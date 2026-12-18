# On-demand EKS Auto Mode with GitHub ARC

This repository provisions a cost-conscious Amazon EKS Auto Mode environment at 08:00 IST on weekdays, deploys GitHub Actions Runner Controller (ARC), runs the retail-store application CI/CD on ephemeral ARC runners, and removes the environment at 21:00 IST. Manual create/destroy is supported. AWS authentication uses repository access-key secrets only; the solution creates no GitHub OIDC provider, trust policy, or `id-token` permission.

## What is implemented

- Independent S3 states for persistent and ephemeral resources, using Terraform native S3 lockfiles.
- Persistent encrypted ECR repositories, lifecycle-state SSM parameter, atomic DynamoDB lease table, attachable automation IAM policies, and optional persistent VPC.
- Ephemeral VPC/NAT (or persistent/existing networking), EKS cluster/node IAM, API access entries, security group, and EKS Auto Mode compute/storage/load balancing.
- Resilient weekday retry windows with five-minute opportunities, idempotent state guards, guarded delayed runs, manual lifecycle dispatch, environment concurrency, account validation, plan/apply workflow reuse, and post-run summaries.
- Official ARC controller and runner-scale-set charts using a GitHub App. The POC defaults to zero idle runners and Docker-in-Docker mode.
- Local ARC smoke and five-service test/build/push/deploy/smoke workflows that consume the official `aws-containers/retail-store-sample-app` repository at an immutable commit.
- Ordered runner drain, workload/LB/PVC cleanup, ARC uninstall, Terraform destroy, and ownership-scoped verification helpers.

## Repository map

| Path | Purpose |
|---|---|
| `terraform/bootstrap/backend` | One-time protected S3 backend creation |
| `terraform/environments/dev/persistent` | ECR, coordination, policies, optional shared VPC |
| `terraform/environments/dev/ephemeral` | Daily EKS Auto Mode and optional daily VPC |
| `terraform/modules` | Reusable ownership-focused modules |
| `.github/workflows` | Validation, bootstrap, reusable Terraform/ARC, and lifecycle orchestration |
| `scripts` | Config, locking, ARC, application validation, cleanup, and verification |
| `config/dev.yaml` | Non-secret environment source of truth |

## Required GitHub configuration

Create one protected `dev` Environment in this repository. Store both IAM users' access keys there with separate names:

- `INFRA_AWS_ACCESS_KEY_ID`, `INFRA_AWS_SECRET_ACCESS_KEY`
- `APP_AWS_ACCESS_KEY_ID`, `APP_AWS_SECRET_ACCESS_KEY`
- `GH_APP_PRIVATE_KEY` (`dev` only)

Set these variables in the infrastructure repository:

- `AWS_REGION`, `AWS_ACCOUNT_ID`, `TF_STATE_BUCKET`
- `APP_AWS_PRINCIPAL_ARN` (dedicated application IAM user ARN)
- `GH_APP_ID`, `GH_APP_INSTALLATION_ID`
- `PROJECT_NAME`, `CLUSTER_NAME`, `ARC_RUNNER_NAME`, `APP_NAMESPACE`, `STATE_PARAMETER`
- `APP_SOURCE_REPOSITORY=aws-containers/retail-store-sample-app`, `APP_SOURCE_REF=main`

The detailed values and GitHub App permissions are in [setup-guide.md](docs/setup-guide.md).

## First deployment

1. Review `config/dev.yaml`, especially region, AZs, CIDRs, Kubernetes/chart versions, repository, and names.
2. Create two IAM users manually: one bootstrap/infrastructure user and one application user. Do not create their access keys with Terraform.
3. Put both users' access keys in the `dev` GitHub Environment using the prefixed secret names above.
4. Run **Bootstrap Persistent Infrastructure** with `bootstrap_backend=true` once. Attach the output infrastructure/application policies to the respective users, then rotate the temporary bootstrap credential if one was used.
5. Install the GitHub App on this infrastructure repository so ARC can register repository-scoped runners.
6. Run **EKS Daily Lifecycle** manually with `create`. It resolves the official sample's configured branch to an immutable SHA, then executes the local ARC smoke and application workflows. Verify both complete, then run `destroy`.

No AWS apply/destroy has been executed from this workspace. Those operations are intentionally left behind protected manual GitHub workflows because they create or delete billable resources.

## Scheduling and cost

The resilient weekday schedule provides a retry window every five minutes. Creation is attempted from 08:00 through 08:55 IST (`*/5 8 * * 1-5`, `Asia/Kolkata`); destruction is attempted from 21:00 through 21:55 IST (`*/5 21 * * 1-5`, `Asia/Kolkata`). After the first successful operation, the lifecycle-state guard turns later attempts into successful no-ops: create skips when the environment is already `ONLINE`, and destroy skips when it is already `OFFLINE`. The DynamoDB lease and GitHub concurrency group continue to prevent overlapping mutations. GitHub may still delay or drop an individual schedule event, so the twelve opportunities reduce the chance of missing an operation without claiming exact-time execution. A delayed create is rejected outside 07:30–13:00 IST; a delayed destroy is accepted from 20:30 through 07:29 IST. A schedule marks operation start, not completion.

The POC uses one NAT gateway and zero idle ARC runners. NAT gateway and EKS control-plane charges remain while the ephemeral environment exists. Set `network.persistent: true` to retain networking, or `create_vpc: false` to use an existing VPC. See [architecture.md](docs/architecture.md) and [deployment-flow.md](docs/deployment-flow.md).

## Local checks

Install Terraform, `yq` v4, `jq`, ShellCheck, Actionlint, and Trivy before running the full local suite.

```bash
terraform fmt -check -recursive
bash -n scripts/*.sh
tests/integration/static-acceptance.sh
terraform -chdir=terraform/environments/dev/persistent init -backend=false
terraform -chdir=terraform/environments/dev/persistent validate
terraform -chdir=terraform/environments/dev/ephemeral init -backend=false
terraform -chdir=terraform/environments/dev/ephemeral validate
```

CI additionally runs TFLint, Trivy configuration scanning, ShellCheck, and Actionlint.

