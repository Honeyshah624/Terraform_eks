# Setup guide

## 1. AWS prerequisites

Choose an AWS account and region with EKS Auto Mode support and sufficient EIP/NAT/VPC/EKS quotas. Create a globally unique S3 bucket name in the `TF_STATE_BUCKET` GitHub variable; the bootstrap workflow creates it.

Create two non-root IAM users manually:

- Infrastructure user: initially needs enough permission to create the protected backend, ECR, DynamoDB, SSM, IAM policies/roles, VPC/EC2 networking, CloudWatch Logs, and EKS. After bootstrap, attach the generated `*-infrastructure-cicd` policy.
- Application user: attach the generated `*-application-cicd` policy. Its ARN must be `APP_AWS_PRINCIPAL_ARN`; Terraform creates a namespace-scoped EKS access entry.

Create access keys outside Terraform and store them only in GitHub secrets. See [aws-permissions.md](aws-permissions.md).

## 2. GitHub App

Create and install a GitHub App on this infrastructure repository. Required repository permissions are Actions **read/write**, Administration **read/write** (runner registration), and Metadata **read**. Generate a private key. Configure `GH_APP_ID`, `GH_APP_INSTALLATION_ID`, and secret `GH_APP_PRIVATE_KEY` in the `dev` Environment. The private key is materialized only in a temporary runner file while creating the Kubernetes ARC auth secret and is removed afterward.

## 3. GitHub environments and values

Create one protected environment in this repository:

- `dev`: infrastructure IAM user credentials, application IAM user credentials, and `GH_APP_PRIVATE_KEY`. Require reviewers here if manual create/destroy approval is desired.

Infrastructure repository variables:

| Variable | Example/meaning |
|---|---|
| `AWS_REGION` | Must match `config/dev.yaml` |
| `AWS_ACCOUNT_ID` | 12-digit expected account |
| `TF_STATE_BUCKET` | Globally unique backend bucket |
| `APP_AWS_PRINCIPAL_ARN` | Application IAM user ARN |
| `GH_APP_ID` / `GH_APP_INSTALLATION_ID` | Numeric GitHub App identifiers |
| `PROJECT_NAME` | `retail-store` |
| `CLUSTER_NAME` | `retail-store-dev` |
| `ARC_RUNNER_NAME` | `retail-store-dev-arc` |
| `APP_NAMESPACE` | `retail-store` |
| `STATE_PARAMETER` | `/retail-store-dev/lifecycle/state` |
| `APP_SOURCE_REPOSITORY` | `aws-containers/retail-store-sample-app` |
| `APP_SOURCE_REF` | `main` |

The `dev` environment requires `INFRA_AWS_ACCESS_KEY_ID`, `INFRA_AWS_SECRET_ACCESS_KEY`, `APP_AWS_ACCESS_KEY_ID`, and `APP_AWS_SECRET_ACCESS_KEY`. Keep separate IAM users even though their secrets share one GitHub environment. It also requires `GH_APP_PRIVATE_KEY`.

## 4. Application integration

The AWS-owned repository is treated as a read-only source repository; no workflow files are copied into it. `.github/workflows/retail-application.yml` runs in this repository, validates the configured source, resolves `main` to an immutable commit, checks out `aws-containers/retail-store-sample-app`, and builds its five service Dockerfiles. The lifecycle workflow is the trusted trigger, so untrusted pull-request code never runs on ARC.

Because this repository does not control the upstream AWS repository, an upstream push cannot directly fire this workflow. Each scheduled or manual lifecycle create deploys the latest commit on the configured trusted branch. Pin `application.branch` and `APP_SOURCE_REF` to a release tag or full commit if you need a fully fixed release.

## 5. Bootstrap and first cycle

1. Run `Bootstrap Persistent Infrastructure` with environment `dev` and `bootstrap_backend=true`.
2. Attach the two output policies to their users. Update the secrets if credentials change.
3. Run `EKS Daily Lifecycle` → `create`.
4. Confirm state transitions to `ONLINE`, the ARC smoke workflow succeeds, five `sha-<commit>` images exist, deployments are available, and the UI URL responds.
5. Run `EKS Daily Lifecycle` → `destroy` and confirm `OFFLINE` while the state bucket and ECR remain.

To add an environment, copy the thin `terraform/environments/dev` roots to the new name, add `config/<environment>.yaml`, add the environment to workflow input choices, and configure the corresponding protected GitHub environment. Modules and operational scripts require no rewrite.

