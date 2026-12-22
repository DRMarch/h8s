# ============================================================
# Migrated from kubernetes-secret-generator to Vault + ESO
# ============================================================
# These 9 secrets previously carried
# `secret-generator.v1.mittwald.de/autogenerate` annotations. Their values
# are now stored in Vault and synced into Kubernetes by ExternalSecrets.
#
# Existing values are preserved on the first apply: the push script
# (scripts/vault-seed-or-push.sh) copies the live Kubernetes Secret into
# Vault when the Vault path does not exist yet, instead of overwriting it
# with a freshly generated value. The random_password resources below are
# only used as the fallback for a fresh cluster (or after deliberately
# deleting the Vault path and replacing the resources).
#
# IMPORTANT: do not add outputs for these random_password resources. On a
# migrated cluster the value in Terraform state is only the unused fallback;
# the authoritative value lives in Vault / the ESO-managed Kubernetes Secret.
# ============================================================

locals {
  secret_generator_script = "${abspath(path.module)}/scripts/vault-seed-or-push.sh"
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
      K8S_NAMESPACE   = "cloudnative-pg"
      K8S_SECRET      = "pg-default-credentials"
      FALLBACK_JSON = jsonencode({
        username = "admin"
        password = random_password.cnpg_default_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "open-webui"
      K8S_SECRET      = "cnpg-openwebui-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "openwebui"
        password = random_password.cnpg_openwebui_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "mlflow"
      K8S_SECRET      = "cnpg-mlflow-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "mlflow"
        password = random_password.cnpg_mlflow_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "endurain"
      K8S_SECRET      = "cnpg-endurain-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "endurain"
        password = random_password.cnpg_endurain_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "harbor"
      K8S_SECRET      = "cnpg-harbor-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "harbor"
        password = random_password.cnpg_harbor_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "immich"
      K8S_SECRET      = "cnpg-immich-user-credentials"
      FALLBACK_JSON = jsonencode({
        username = "immich"
        password = random_password.cnpg_immich_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "harbor"
      K8S_SECRET      = "harbor-admin-credentials"
      FALLBACK_JSON = jsonencode({
        HARBOR_ADMIN_USERNAME = "admin"
        HARBOR_ADMIN_PASSWORD = random_password.harbor_admin_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "garage"
      K8S_SECRET      = "garage-admin-token"
      FALLBACK_JSON = jsonencode({
        "admin-token" = random_password.garage_admin_token.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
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
      K8S_NAMESPACE   = "monitoring"
      K8S_SECRET      = "grafana-admin-credentials"
      FALLBACK_JSON = jsonencode({
        GF_SECURITY_ADMIN_USER     = "admin"
        GF_SECURITY_ADMIN_PASSWORD = random_password.grafana_admin_password.result
      })
    }

    command = <<-EOT
      set -eu
      export VAULT_TOKEN="$(${local.vault_token_cmd})"
      bash '${local.secret_generator_script}'
    EOT
  }
}
