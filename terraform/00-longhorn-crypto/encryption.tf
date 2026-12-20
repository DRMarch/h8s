# OpenTofu state/plan encryption (https://opentofu.org/docs/language/state/encryption/)
#
# The passphrase is supplied by the ../tf wrapper as
# TF_VAR_state_encryption_passphrase from terraform/secrets.env.age.
# It must be at least 16 characters; use a dedicated random value
# (`openssl rand -hex 32`) and escrow it like any other secret.
#
# WARNING: once state/plan files are encrypted, losing this passphrase makes
# them unrecoverable.
variable "state_encryption_passphrase" {
  description = "Passphrase used by OpenTofu to encrypt state and plan files. Injected as TF_VAR_state_encryption_passphrase by ../tf from terraform/secrets.env.age."
  type        = string
  sensitive   = true
}

terraform {
  encryption {
    key_provider "pbkdf2" "state" {
      passphrase               = var.state_encryption_passphrase
      encrypted_metadata_alias = "h8s-state"
    }

    method "aes_gcm" "state" {
      keys = key_provider.pbkdf2.state
    }

    state {
      method   = method.aes_gcm.state
      enforced = true
    }

    plan {
      method   = method.aes_gcm.state
      enforced = true
    }
  }
}
