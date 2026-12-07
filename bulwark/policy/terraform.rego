package main

import rego.v1

# bulwark Terraform policies, evaluated by conftest against HCL2 input.
# Each deny rule maps to one planted violation in terraform/insecure and is
# satisfied by terraform/secure.

# --- S3 buckets must not be publicly readable/writable ------------------------
public_acls := {"public-read", "public-read-write"}

deny contains msg if {
	some name
	acl := input.resource.aws_s3_bucket_acl[name].acl
	public_acls[acl]
	msg := sprintf("S3 bucket ACL %q on aws_s3_bucket_acl.%s is public", [acl, name])
}

# --- Security groups must not expose SSH to the world -------------------------
deny contains msg if {
	some name
	sg := input.resource.aws_security_group[name]
	sg.ingress.from_port <= 22
	sg.ingress.to_port >= 22
	sg.ingress.cidr_blocks[_] == "0.0.0.0/0"
	msg := sprintf("Security group %s exposes SSH (22) to 0.0.0.0/0", [name])
}

# --- EBS volumes must be encrypted at rest ------------------------------------
deny contains msg if {
	some name
	vol := input.resource.aws_ebs_volume[name]
	vol.encrypted == false
	msg := sprintf("EBS volume %s is not encrypted", [name])
}

# --- IAM policies must not grant wildcard action/resource ---------------------
deny contains msg if {
	some name
	policy := input.resource.aws_iam_policy[name].policy
	contains(policy, "\"*\"")
	msg := sprintf("IAM policy %s grants a wildcard (\"*\") action or resource", [name])
}
