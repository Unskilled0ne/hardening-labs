# Least privilege: the app may READ its own secrets and nothing else.
# No write, no access to other teams' paths, no list of the whole tree.
path "secret/data/app/*" {
  capabilities = ["read"]
}
