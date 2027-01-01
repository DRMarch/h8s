
resource "local_file" "setup" {
  filename = "${path.module}/${local.project_root}/SETUP.md"
  content = templatefile("${path.module}/templates/SETUP.md.tftpl", {
    kube_vip_ip = var.kube_vip_ip
  })
}

##################
## Cert Manager ##
##################
# Certificates
resource "local_file" "certificates_argocd" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/argocd-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/argocd-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_garage" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/garage-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/garage-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_grafana" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/grafana-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/grafana-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_harbor" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/harbor-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/harbor-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_authelia" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/authelia-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/authelia-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_endurain" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/endurain-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/endurain-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_renovate" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/renovate-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/renovate-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_hubble" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/hubble-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/hubble-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_excalidraw" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/excalidraw-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/excalidraw-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_wildcard_drmarchent" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/wildcard-drmarchent-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/wildcard-drmarchent-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_longhorn" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/longhorn-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/longhorn-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_bytestash" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/bytestash-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/bytestash-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_searxng" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/searxng-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/searxng-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_chat" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/chat-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/chat-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_memory_service" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/memory-service-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/memory-service-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_mlflow" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/mlflow-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/mlflow-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_grimmory" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/grimmory-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/grimmory-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_immich" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/immich-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/immich-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_karakeep" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/karakeep-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/karakeep-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "certificates_jellyfin" {
  filename = "${path.module}/${local.project_root}/networking/cert-manager/resources/certificates/jellyfin-homelab-local.yaml"
  content = templatefile("${path.module}/templates/networking/cert-manager/resources/certificates/jellyfin-homelab-local.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

############
## Cilium ##
############

resource "local_file" "coredns_lan_pool" {
  filename = "${path.module}/${local.project_root}/networking/cilium/resources/coredns-lan-pool.yaml"
  content = templatefile("${path.module}/templates/networking/cilium/resources/coredns-lan-pool.yaml.tftpl", {
    coredns_ip = var.coredns_ip
  })
}

resource "local_file" "gateway_lan_pool" {
  filename = "${path.module}/${local.project_root}/networking/cilium/resources/gateway-lan-pool.yaml"
  content = templatefile("${path.module}/templates/networking/cilium/resources/gateway-lan-pool.yaml.tftpl", {
    gateway_lan_ip = var.gateway_lan_ip
  })
}

resource "local_file" "gateway_cloudflare_tunnel_pool" {
  filename = "${path.module}/${local.project_root}/networking/cilium/resources/gateway-cloudflare-tunnel-pool.yaml"
  content = templatefile("${path.module}/templates/networking/cilium/resources/gateway-cloudflare-tunnel-pool.yaml.tftpl", {
    gateway_cloudflare_ip = var.gateway_cloudflare_ip
  })
}

#############
## CoreDNS ##
#############

resource "local_file" "coredfile_coredns_lan" {
  filename = "${path.module}/${local.project_root}/networking/coredns/corefile-configmap.yaml"
  content = templatefile("${path.module}/templates/networking/coredns/corefile-configmap.yaml.tftpl", {
    gateway_lan_ip            = var.gateway_lan_ip
    kubernetes_domain         = var.kubernetes_domain
    kubernetes_domain_escaped = local.kubernetes_domain_escaped
  })
}

#############
## Gateway ##
#############
# Gateways
resource "local_file" "gateway_default" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/gateways/lan.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/gateways/lan.yaml.tftpl", {
    gateway_lan_ip    = var.gateway_lan_ip
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "gateway_cloudflare_tunnel" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/gateways/cloudflared-tunnel.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/gateways/cloudflared-tunnel.yaml.tftpl", {
    gateway_cloudflare_ip = var.gateway_cloudflare_ip
    kubernetes_domain     = var.kubernetes_domain
  })
}

# HTTP Routes
resource "local_file" "http_route_argocd" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/argocd.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/argocd.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_garage" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/garage.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/garage.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_grafana" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/grafana.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/grafana.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_harbor" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/harbor.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/harbor.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_authelia" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/authelia.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/authelia.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_endurain" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/endurain.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/endurain.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_renovate" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/renovate.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/renovate.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_hubble" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/hubble.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/hubble.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_longhorn" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/longhorn.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/longhorn.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_excalidraw" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/excalidraw.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/excalidraw.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_bytestash" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/bytestash.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/bytestash.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_searxng" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/searxng.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/searxng.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_memory_service" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/memory-service.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/memory-service.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_mlflow" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/mlflow.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/mlflow.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_grimmory" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/grimmory.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/grimmory.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_immich" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/immich.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/immich.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_karakeep" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/karakeep.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/karakeep.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_jellyfin" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/jellyfin.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/jellyfin.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_llm" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/llm.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/llm.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_openwebui" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/openwebui.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/openwebui.yaml.tftpl", {
    kubernetes_domain = var.kubernetes_domain
  })
}

resource "local_file" "http_route_http_to_https_redirect" {
  filename = "${path.module}/${local.project_root}/networking/gateway/resources/http-routes/http-to-https-redirect.yaml"
  content = templatefile("${path.module}/templates/networking/gateway/resources/http-routes/http-to-https-redirect.yaml.tftpl", {
  })
}

############
## Garage ##
############

resource "local_file" "garage_kustomization" {
  filename = "${path.module}/${local.project_root}/storage/garage/resources/kustomization.yaml"
  content = templatefile("${path.module}/templates/storage/garage/kustomization.yaml.tftpl", {
    bucket_names = keys(var.s3_buckets)
  })
}

## Buckets
resource "local_file" "garage_bucket_kustomization" {
  for_each = var.s3_buckets
  filename = "${path.module}/${local.project_root}/storage/garage/resources/buckets/${each.key}/kustomization.yaml"
  content = templatefile("${path.module}/templates/storage/garage/bucket/kustomization.yaml.tftpl", {
    import_key = each.value.import_key
  })
}

resource "local_file" "garage_bucket_bucket" {
  for_each = var.s3_buckets
  filename = "${path.module}/${local.project_root}/storage/garage/resources/buckets/${each.key}/bucket.yaml"
  content = templatefile("${path.module}/templates/storage/garage/bucket/bucket.yaml.tftpl", {
    bucket_name = each.key
    max_size    = each.value.max_size
  })
}

resource "local_file" "garage_bucket_key" {
  for_each = var.s3_buckets
  filename = "${path.module}/${local.project_root}/storage/garage/resources/buckets/${each.key}/key.yaml"
  content = templatefile("${path.module}/templates/storage/garage/bucket/key.yaml.tftpl", {
    bucket_name = each.key
    import_key  = each.value.import_key
  })
}

resource "local_file" "garage_bucket_creds_externalsecret" {
  for_each = { for name, cfg in var.s3_buckets : name => cfg if cfg.import_key }
  filename = "${path.module}/${local.project_root}/storage/garage/resources/buckets/${each.key}/garage-creds-externalsecret.yaml"
  content = templatefile("${path.module}/templates/storage/garage/bucket/garage-creds-externalsecret.yaml.tftpl", {
    bucket_name = each.key
  })
}

##################
## Authelia ESO ##
##################
# ExternalSecrets that pull static values from Vault (replaces ESO Password generators)

resource "local_file" "authelia_encryption_key_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/encryption-key-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/encryption-key-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_session_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/session-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/session-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_hmac_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/hmac-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/hmac-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_admin_password_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/admin-password-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/admin-password-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_guest_password_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/guest-password-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/guest-password-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_grafana_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/grafana-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/grafana-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_cnpg_credentials_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/cnpg-credentials-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/cnpg-credentials-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_argocd_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/argocd-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/argocd-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_openwebui_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/openwebui-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/openwebui-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_bytestash_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/bytestash-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/bytestash-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_endurain_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/endurain-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/endurain-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_mlflow_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/mlflow-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/mlflow-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_grimmory_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/grimmory-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/grimmory-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_immich_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/immich-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/immich-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_karakeep_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/karakeep-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/karakeep-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "authelia_jellyfin_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/security/authelia/helm/resources/jellyfin-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/security/authelia/jellyfin-client-secret-externalsecret.yaml.tftpl", {})
}

resource "local_file" "argocd_dex_oidc_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/ci-cd/argo-cd/resources/dex-oidc-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/ci-cd/argo-cd/dex-oidc-secret-externalsecret.yaml.tftpl", {})
}

#####################
## Grafana OIDC ESO ##
#####################

resource "local_file" "grafana_oidc_client_secret_externalsecret" {
  filename = "${path.module}/${local.project_root}/monitoring/grafana/resources/oidc-client-secret-externalsecret.yaml"
  content  = templatefile("${path.module}/templates/monitoring/grafana/grafana-oidc-client-secret-externalsecret.yaml.tftpl", {})
}

#############
## Higress ##
#############
# OpenCode Go provider credentials. The number of api-token entries is driven
# by var.opencode_go_api_token_count and must match the length of
# var.opencode_go_api_keys in terraform/02-vault-secrets.

resource "local_file" "higress_opencode_go_externalsecret" {
  filename = "${path.module}/${local.project_root}/networking/higress/resources/opencode-go-externalsecret.yaml"
  content = templatefile("${path.module}/templates/networking/higress/resources/opencode-go-externalsecret.yaml.tftpl", {
    token_count = var.opencode_go_api_token_count
  })
}

resource "local_file" "higress_ai_proxy_opencode_go" {
  filename = "${path.module}/${local.project_root}/networking/higress/resources/wasmplugins/ai-proxy-opencode-go.yaml"
  content = templatefile("${path.module}/templates/networking/higress/resources/wasmplugins/ai-proxy-opencode-go.yaml.tftpl", {
    token_count = var.opencode_go_api_token_count
  })
}

resource "local_file" "higress_ai_proxy_opencode_zen" {
  filename = "${path.module}/${local.project_root}/networking/higress/resources/wasmplugins/ai-proxy-opencode-zen.yaml"
  content = templatefile("${path.module}/templates/networking/higress/resources/wasmplugins/ai-proxy-opencode-zen.yaml.tftpl", {
    token_count = var.opencode_go_api_token_count
  })
}

