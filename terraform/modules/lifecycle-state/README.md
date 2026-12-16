# Lifecycle state

Creates an SSM status parameter and an on-demand DynamoDB table. Scripts use conditional DynamoDB writes for an atomic cross-repository lease; SSM is observability/state, not the lock.
