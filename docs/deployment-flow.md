# Deployment and destruction flow

Creation acquires the DynamoDB lease, writes `PROVISIONING`, validates the account and delayed-run window, applies the ephemeral root, configures kube access, installs ARC and its GitHub App secret, writes `ARC_READY`, runs the disposable ARC test, writes `DEPLOYING`, waits for the application workflow's final result, writes `ONLINE`, and releases the lease.

Destruction acquires the lease, immediately writes `DESTROYING`, scales ARC to zero, and waits for active ephemeral runners. At the configured timeout it cancels only active/queued `arc-smoke.yml` and `retail-application.yml` runs, gives runners a final grace period, then removes any remaining runner pods. It next removes application ingress/load balancer services and Helm releases, deletes the application namespace, uninstalls the runner scale set before the controller, destroys only the ephemeral Terraform state, writes `OFFLINE`, and releases the lease.

If a step fails, finalization writes `FAILED` and returns failure. The lock TTL provides recovery from a terminated workflow. A rerun is safe: Terraform, Helm upgrade/install, namespace creation, cleanup, and absent-cluster destroy are idempotent.

## Manual tests

- Create twice: second apply should report no infrastructure drift and Helm upgrades should converge.
- Destroy twice: an absent cluster skips Kubernetes cleanup and Terraform destroy is a no-op.
- Trigger application while `OFFLINE`/`DESTROYING`: preflight must fail before an ARC job is queued.
- Run the ARC smoke workflow: observe a runner pod appear and disappear after completion.
- Confirm ECR and both state/coordination resources remain after daily destroy.
- Check EC2, NAT Gateway, EIP, ELBv2, and EBS consoles using `Project`, `Environment`, and `Lifecycle` tags.

