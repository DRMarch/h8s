variable "longhorn_luks_key" {
  description = "Longhorn LUKS passphrase from BOOTSTRAP_LONGHORN_LUKS_KEY."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.longhorn_luks_key)) > 0 && var.longhorn_luks_key != "CHANGEME"
    error_message = "longhorn_luks_key must not be empty or CHANGEME."
  }
}
