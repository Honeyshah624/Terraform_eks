# Architecture

## Ownership and lifecycle

```text
Persistent S3 state bucket
├── persistent state
│   ├── ECR repositories (ui, catalog, cart, orders, checkout)
│   ├── SSM lifecycle state
│   ├── DynamoDB atomic lifecycle lease
│   ├── automation IAM policies
│   └── optional persistent VPC/NAT
└── ephemeral state
    ├── optional daily VPC/subnets/NAT
    ├── EKS Auto Mode cluster
    ├── cluster and node IAM roles
    ├── EKS API access entries
    └── cluster security group

EKS (not Terraform state)
├── ARC controller/listener/runner scale set
├── ephemeral ARC runner pods
└── retail-store namespace, workloads, NLB and disposable storage
```

The lifecycle workflow always runs on a GitHub-hosted runner. ARC cannot participate in infrastructure create/destroy because ARC disappears with the cluster. After EKS is active, the workflow restricts its public API endpoint to the GitHub-hosted runner's current `/32`, installs ARC, proves it with a disposable workload, and dispatches the application workflow. IAM authentication and EKS access entries remain mandatory.

The application workflow has a small GitHub-hosted preflight. It permits only the configured official AWS source and resolves its branch to an immutable commit. All test, image build/push, Helm deployment, rollout, and smoke-test jobs run on ARC. The AWS-owned source repository is not modified, and pull-request code is never dispatched to self-hosted runners.

## Coordination

GitHub concurrency serializes same-repository lifecycle and application runs. A DynamoDB conditional `PutItem` creates an atomic lifecycle lease with a three-hour TTL. SSM exposes `OFFLINE`, `PROVISIONING`, `ARC_READY`, `DEPLOYING`, `ONLINE`, `DESTROYING`, or `FAILED`; it is not treated as a lock. The application preflight accepts `ARC_READY`, `DEPLOYING`, and `ONLINE`. Destruction writes `DESTROYING` before draining runners, so new deployments fail before acquiring ARC capacity.

## Design decisions

- Direct AWS provider resources keep module ownership explicit and avoid wrapper-module drift.
- Auto Mode enables compute, block storage, and load balancing together, uses API authentication, and creates no managed node group, IAM OIDC provider, or extra Karpenter controller.
- Built-in `system` and `general-purpose` NodePools are configurable through `eks.node_pools`. Custom NodePool/NodeClass manifests are deliberately not added to this POC because built-ins satisfy the workloads and avoid a second Kubernetes IaC lifecycle.
- ARC uses the supported `dind` container mode. It requires privileged Docker sidecars; runner namespaces, trusted branches, GitHub App scope, and ephemeral pods limit exposure. A rootless BuildKit migration is recommended before production multi-tenant use.

Version choices were checked against the [AWS EKS Auto Mode resource requirements](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eks_cluster), [AWS Auto Mode documentation](https://docs.aws.amazon.com/eks/latest/userguide/create-cluster-auto.html), and [GitHub ARC scale-set documentation](https://docs.github.com/actions/how-tos/manage-runners/use-actions-runner-controller/deploy-runner-scale-sets).

