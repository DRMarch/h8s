variable "kube_vip_ip" {
  description = "LAN fixed IP for the cluster"
  type        = string
  default     = "192.168.1.10"
}


variable "coredns_ip" {
  description = "LAN fixed IP for the coredns"
  type        = string
  default     = "192.168.1.11"
}

variable "gateway_lan_ip" {
  description = "LAN fixed IP for ingress traffic into the cluster services"
  type        = string
  default     = "192.168.1.12"
}


variable "gateway_cloudflare_ip" {
  description = "Fixed IP for the cloudflare tunnel gateway service"
  type        = string
  default     = "20.0.0.0"
}


variable "kubernetes_domain" {
  description = "The domain name for ingress traffic into the cluster services"
  type        = string
  default     = "drmarchent.com"
}


variable "s3_buckets" {
  description = "Garage S3 buckets to template out, keyed by bucket name. max_size sets the GarageBucket quota. When import_key is true the GarageKey imports its key material from the garage-<name>-creds secret, and the ExternalSecret that populates it from Vault (garage/<name>-garage-credentials) is rendered alongside."
  type = map(object({
    max_size   = optional(string, "10Gi")
    import_key = optional(bool, false)
  }))
  default = {
    default = {}
    mlflow = {
      max_size   = "1Gi"
      import_key = true
    }
  }
}

variable "opencode_go_api_token_count" {
  description = "Number of api-token entries to render into the Higress OpenCode Go ExternalSecret and the ai-proxy-opencode-{go,zen} WasmPlugins. Must equal length(var.opencode_go_api_keys) in terraform/02-vault-secrets."
  type        = number
  default     = 1

  validation {
    condition     = var.opencode_go_api_token_count >= 1
    error_message = "opencode_go_api_token_count must be at least 1."
  }
}
