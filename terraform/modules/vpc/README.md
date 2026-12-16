# VPC

Creates public/private subnets across the configured AZs. NAT can be disabled, shared (`single`, the POC default), or one per AZ. EKS nodes run in private subnets; public subnets are reserved for internet-facing load balancers.
