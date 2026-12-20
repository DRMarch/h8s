variable "vault_namespace" {
  description = "Kubernetes namespace where Vault is deployed"
  type        = string
  default     = "vault"
}

variable "vault_pod" {
  description = "Name of the Vault pod to exec into"
  type        = string
  default     = "vault-0"
}

variable "vault_kv_mount" {
  description = "Vault KV v2 secrets engine mount path"
  type        = string
  default     = "kubernetes-homelab"
}

variable "vault_token_file" {
  description = "Path to file containing the Vault root token (JSON with .root_token key). Omit if TF_VAR_vault_token is set in terraform/secrets.env.age."
  type        = string
  default     = ""
}

variable "authelia_docker_image" {
  description = "Authelia Docker image used for crypto hash generation"
  type        = string
  default     = "ghcr.io/authelia/authelia:latest"
}

# ---- Bring-Your-Own Secrets (TF_VAR_* from terraform/secrets.env.age) ----

variable "vault_token" {
  description = "Vault root token. Set this OR vault_token_file. Takes precedence over vault_token_file."
  type        = string
  default     = ""
  sensitive   = true
}

variable "github_pat_token" {
  description = "GitHub fine-grained PAT for Renovate (Contents r/w, Pull requests r/w, Metadata r/o)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "discord_webhook_url" {
  description = "Discord webhook URL for Alertmanager cluster alerts"
  type        = string
  default     = ""
  sensitive   = true
}

variable "model_watch_webhook_url" {
  description = "Discord webhook URL for model-watch model change notifications. Written to kubernetes-homelab/model-watch/webhook-url (field: url) and consumed by the model-watch CronJob via ESO."
  type        = string
  default     = ""
  sensitive   = true
}

variable "github_release_monitor_github_token" {
  description = "GitHub PAT with no scopes (public repo access) for github-release-monitor. Written to kubernetes-homelab/github-release-monitor/config (field: github-token) and consumed via ESO. Raises the GitHub API rate limit from 60 to 5000 requests/hour."
  type        = string
  default     = ""
  sensitive   = true
}

variable "github_release_monitor_discord_webhook_url" {
  description = "Discord webhook URL for the release-notifications channel (github-release-monitor alerts). Written to kubernetes-homelab/github-release-monitor/discord-webhook (field: url) and consumed via ESO, which converts it to Apprise's discord:// scheme."
  type        = string
  default     = ""
  sensitive   = true
}

variable "opencode_go_api_keys" {
  description = "Ordered list of OpenCode Go API keys. Written to kubernetes-homelab/higress/opencode-go as api-token-1..N for Higress token failover. Each key should belong to an independent usage quota. Keep this list length in sync with opencode_go_api_token_count in terraform/01-templates. Leave empty to skip Vault provisioning."
  type        = list(string)
  default     = []
  sensitive   = true
}

variable "openrouter_api_key" {
  description = "OpenRouter API key. Written to kubernetes-homelab/higress/openrouter (field: api-key) and consumed via ESO by the Higress ai-proxy provider."
  type        = string
  default     = ""
  sensitive   = true
}

variable "longhorn_b2_access_key_id" {
  description = "Backblaze B2 application key ID for Longhorn and Vault snapshot backups. Written to kubernetes-homelab/longhorn/b2 (field: AWS_ACCESS_KEY_ID) and consumed via ESO. Leave empty or CHANGEME to skip Vault provisioning."
  type        = string
  default     = ""
  sensitive   = true
}

variable "longhorn_b2_secret_access_key" {
  description = "Backblaze B2 application key secret for Longhorn and Vault snapshot backups. Written to kubernetes-homelab/longhorn/b2 (field: AWS_SECRET_ACCESS_KEY) and consumed via ESO. Leave empty or CHANGEME to skip Vault provisioning."
  type        = string
  default     = ""
  sensitive   = true
}
