# S3 backend

Creates a versioned, encrypted, private S3 bucket protected from Terraform deletion. Terraform 1.10+ uses a `.tflock` object in this bucket through `use_lockfile = true`; no DynamoDB state-lock table is needed.

