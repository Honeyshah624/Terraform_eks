output "bucket_name" {
  value = module.backend.bucket_name
}
output "backend_hcl_example" {
  value = <<-EOT
bucket       = "${module.backend.bucket_name}"
region       = "${var.aws_region}"
encrypt      = true
use_lockfile = true
EOT
}
