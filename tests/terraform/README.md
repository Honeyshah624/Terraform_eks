# Terraform tests

CI initializes and validates each Terraform root independently, runs recursive TFLint, and scans configuration with Trivy. Live repeated apply/destroy tests are intentionally manual because they create billable AWS resources.

