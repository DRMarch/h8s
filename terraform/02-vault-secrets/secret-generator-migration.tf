# ============================================================
# Migrated from kubernetes-secret-generator to Vault + ESO
# ============================================================
# These 9 secrets previously carried
# `secret-generator.v1.mittwald.de/autogenerate` annotations. Their values
# are now stored in Vault and synced into Kubernetes by ExternalSecrets.
#
# Existing values were adopted into Vault during the migration. The push
# provisioners below preserve any Vault path that already exists, so normal
# applies and resource replacements never overwrite the migrated values.
# The random_password resources are only used as fallbacks if the Vault path
# is deliberately deleted on a fresh cluster.
#
# IMPORTANT: do not add outputs for these random_password resources. On a
# migrated cluster the value in Terraform state is only the unused fallback;
# the authoritative value lives in Vault / the ESO-managed Kubernetes Secret.
# ============================================================

locals {
  vault_push_or_preserve = <<-EOT
    set -eu
    export VAULT_TOKEN="$(${local.vault_token_cmd})"
    if kubectl exec "$VAULT_POD" -n "$VAULT_NAMESPACE" -- \
        /bin/sh -c 'export VAULT_TOKEN="$1"; vault kv get "$2"' \
        /bin/sh "$VAULT_TOKEN" "${var.vault_kv_mount}/$VAULT_PATH" >/dev/null 2>&1; then
      echo "Vault path ${var.vault_kv_mount}/$VAULT_PATH already exists; preserving."
      exit 0
    fi
    TMP_JSON="$(mktemp)"
    trap 'rm -f "$TMP_JSON"' EXIT
    printf '%s' "$FALLBACK_JSON" | jq -e 'type == "object" and length > 0' >/dev/null
    printf '%s' "$FALLBACK_JSON" > "$TMP_JSON"
    remote_file="/tmp/vault-seed-$$.json"
    kubectl exec -i "$VAULT_POD" -n "$VAULT_NAMESPACE" -- \
      /bin/sh -c 'cat > "$1"' /bin/sh "$remote_file" < "$TMP_JSON"
    kubectl exec "$VAULT_POD" -n "$VAULT_NAMESPACE" -- \
      /bin/sh -c 'export VAULT_TOKEN="$1"; vault kv put "$2" @"$3"; rm -f "$3"' \
      /bin/sh "$VAULT_TOKEN" "${var.vault_kv_mount}/$VAULT_PATH" "$remote_file"
  EOT
}

# ---- CNPG role credentials ----

resource "random_password" "cnpg_default_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "random_password" "cnpg_openwebui_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "random_password" "cnpg_mlflow_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "random_password" "cnpg_endurain_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "random_password" "cnpg_harbor_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "random_password" "cnpg_immich_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "null_resource" "vault_cnpg_default_credentials" {
  triggers = {
    password = random_password.cnpg_default_password.result
    path     = "cnpg/default-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "cnpg/default-credentials"
      FALLBACK_JSON = jsonencode({
        username = "admin"
        password = random_password.cnpg_default_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

resource "null_resource" "vault_cnpg_openwebui_credentials" {
  triggers = {
    password = random_password.cnpg_openwebui_password.result
    path     = "cnpg/openwebui-user-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "cnpg/openwebui-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "openwebui"
        password = random_password.cnpg_openwebui_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

resource "null_resource" "vault_cnpg_mlflow_credentials" {
  triggers = {
    password = random_password.cnpg_mlflow_password.result
    path     = "cnpg/mlflow-user-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "cnpg/mlflow-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "mlflow"
        password = random_password.cnpg_mlflow_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

resource "null_resource" "vault_cnpg_endurain_credentials" {
  triggers = {
    password = random_password.cnpg_endurain_password.result
    path     = "cnpg/endurain-user-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "cnpg/endurain-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "endurain"
        password = random_password.cnpg_endurain_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

resource "null_resource" "vault_cnpg_harbor_credentials" {
  triggers = {
    password = random_password.cnpg_harbor_password.result
    path     = "cnpg/harbor-user-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "cnpg/harbor-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "harbor"
        password = random_password.cnpg_harbor_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

resource "null_resource" "vault_cnpg_immich_credentials" {
  triggers = {
    password = random_password.cnpg_immich_password.result
    path     = "cnpg/immich-user-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "cnpg/immich-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "immich"
        password = random_password.cnpg_immich_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

# ---- Harbor admin credentials ----

resource "random_password" "harbor_admin_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "null_resource" "vault_harbor_admin_credentials" {
  triggers = {
    password = random_password.harbor_admin_password.result
    path     = "harbor/admin-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "harbor/admin-credentials"
      FALLBACK_JSON = jsonencode({
        HARBOR_ADMIN_USERNAME = "admin"
        HARBOR_ADMIN_PASSWORD = random_password.harbor_admin_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

# ---- Garage admin token ----

resource "random_password" "garage_admin_token" {
  length           = 64
  special          = true
  override_special = "+/"
}

resource "null_resource" "vault_garage_admin_token" {
  triggers = {
    token = random_password.garage_admin_token.result
    path  = "garage/admin-token"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "garage/admin-token"
      FALLBACK_JSON = jsonencode({
        "admin-token" = random_password.garage_admin_token.result
      })
    }

    command = local.vault_push_or_preserve
  }
}

# ---- Grafana admin credentials ----

resource "random_password" "grafana_admin_password" {
  length           = 40
  special          = true
  override_special = "+/"
}

resource "null_resource" "vault_grafana_admin_credentials" {
  triggers = {
    password = random_password.grafana_admin_password.result
    path     = "grafana/admin-credentials"
  }

  provisioner "local-exec" {
    environment = {
      VAULT_POD       = var.vault_pod
      VAULT_NAMESPACE = var.vault_namespace
      VAULT_KV_MOUNT  = var.vault_kv_mount
      VAULT_PATH      = "grafana/admin-credentials"
      FALLBACK_JSON = jsonencode({
        GF_SECURITY_ADMIN_USER     = "admin"
        GF_SECURITY_ADMIN_PASSWORD = random_password.grafana_admin_password.result
      })
    }

    command = local.vault_push_or_preserve
  }
}
