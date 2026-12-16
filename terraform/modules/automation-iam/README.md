# Automation IAM policies

Creates attachable policies, never IAM users or access keys. Attach the infrastructure policy to a dedicated infrastructure IAM user and the application policy to a separate application IAM user, then create/rotate their access keys outside Terraform.

