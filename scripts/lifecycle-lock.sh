#!/usr/bin/env bash
# Purpose: Provide an AWS-side atomic lock so create and destroy operations cannot
# modify the same environment concurrently.
# Called by: .github/workflows/eks-lifecycle.yml in guard, error cleanup, and
# finalize stages.
# Acquire conditionally writes a DynamoDB item with expiry; release deletes it
# only when the stored owner matches the current workflow run.
set -euo pipefail
action="${1:?usage: lifecycle-lock.sh acquire|release ENVIRONMENT TABLE OWNER [TTL_SECONDS]}"
environment="${2:?environment required}"
table="${3:?table required}"
owner="${4:?owner required}"
ttl="${5:-7200}"

case "$action" in
  acquire)
    now="$(date +%s)"; expires="$((now + ttl))"
    aws dynamodb put-item --table-name "$table" \
      --item "{\"environment\":{\"S\":\"$environment\"},\"owner\":{\"S\":\"$owner\"},\"expires_at\":{\"N\":\"$expires\"}}" \
      --condition-expression 'attribute_not_exists(environment) OR expires_at < :now' \
      --expression-attribute-values "{\":now\":{\"N\":\"$now\"}}" >/dev/null
    echo "Lifecycle lock acquired by $owner until $expires"
    ;;
  release)
    aws dynamodb delete-item --table-name "$table" \
      --key "{\"environment\":{\"S\":\"$environment\"}}" \
      --condition-expression '#owner = :owner' --expression-attribute-names '{"#owner":"owner"}' \
      --expression-attribute-values "{\":owner\":{\"S\":\"$owner\"}}" >/dev/null
    echo "Lifecycle lock released by $owner"
    ;;
  *) echo "Unsupported action: $action" >&2; exit 2 ;;
esac

