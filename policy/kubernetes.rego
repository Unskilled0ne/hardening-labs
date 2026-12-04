package main

import rego.v1

# phalanx pod-security policies for Kubernetes workloads, evaluated by conftest.
# Each deny maps to a planted weakness in manifests/insecure and is satisfied by
# manifests/secure. Scoped to Deployment pod templates.

containers contains c if {
	some c in input.spec.template.spec.containers
}

pod := input.spec.template.spec

# --- no privileged containers --------------------------------------------------
deny contains msg if {
	some c in containers
	c.securityContext.privileged == true
	msg := sprintf("container %q runs privileged", [c.name])
}

# --- must not allow privilege escalation ---------------------------------------
deny contains msg if {
	some c in containers
	not c.securityContext.allowPrivilegeEscalation == false
	msg := sprintf("container %q does not set allowPrivilegeEscalation: false", [c.name])
}

# --- must run as non-root ------------------------------------------------------
deny contains msg if {
	some c in containers
	c.securityContext.runAsUser == 0
	msg := sprintf("container %q runs as root (runAsUser 0)", [c.name])
}

# --- root filesystem must be read-only -----------------------------------------
deny contains msg if {
	some c in containers
	not c.securityContext.readOnlyRootFilesystem == true
	msg := sprintf("container %q does not set readOnlyRootFilesystem: true", [c.name])
}

# --- must drop ALL capabilities ------------------------------------------------
deny contains msg if {
	some c in containers
	not drops_all(c)
	msg := sprintf("container %q does not drop ALL capabilities", [c.name])
}

drops_all(c) if {
	some cap in c.securityContext.capabilities.drop
	cap == "ALL"
}

# --- images must be pinned (no :latest / untagged) -----------------------------
deny contains msg if {
	some c in containers
	endswith(c.image, ":latest")
	msg := sprintf("container %q uses the floating :latest tag", [c.name])
}

deny contains msg if {
	some c in containers
	not contains(c.image, ":")
	msg := sprintf("container %q uses an untagged image", [c.name])
}

# --- resource limits required --------------------------------------------------
deny contains msg if {
	some c in containers
	not c.resources.limits.memory
	msg := sprintf("container %q has no memory limit", [c.name])
}

# --- no hostPath volumes -------------------------------------------------------
deny contains msg if {
	some v in pod.volumes
	v.hostPath
	msg := sprintf("volume %q mounts a hostPath (%v)", [v.name, v.hostPath.path])
}
