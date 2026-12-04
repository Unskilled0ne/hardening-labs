# Encryption as a service: the app may encrypt and decrypt with the "app"
# key, but can never read or export the key material itself.
path "transit/encrypt/app" {
  capabilities = ["update"]
}
path "transit/decrypt/app" {
  capabilities = ["update"]
}
