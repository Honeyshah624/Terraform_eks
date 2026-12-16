# EKS IAM

Creates only the ephemeral EKS Auto Mode cluster and node roles. It never creates access keys. The cluster trust includes `sts:TagSession`, required by Auto Mode.

