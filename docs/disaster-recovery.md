# Disaster recovery

S3 versioning protects Terraform state and DynamoDB point-in-time recovery protects lifecycle leases. ECR images and persistent networking are outside daily destroy.

For state corruption, stop workflows, acquire an operational maintenance window, download the current and previous S3 object versions, verify the correct root/key, restore the selected version, run `terraform plan -refresh-only`, and only then resume lifecycle jobs. Never copy persistent state over ephemeral state.

If a workflow is terminated mid-create, wait for/clear the expired lease after verifying no run is active, set no state manually, and rerun `create`; Terraform and Helm reconcile partial resources. If terminated mid-destroy, rerun `destroy`; Kubernetes cleanup tolerates missing resources and Terraform continues from remote state.

If the cluster was deleted outside Terraform, run the destroy workflow to reconcile state. If persistent ECR or coordination resources were deleted, restore state-backed resources through the bootstrap workflow before attempting create. Backend deletion is protected with `prevent_destroy`; restore the bucket from an organization backup/process if it is removed outside Terraform.

