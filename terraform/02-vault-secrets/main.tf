# ============================================================
# Vault Secrets Provisioning
# ============================================================
# Generates secrets and pushes them to Vault via `kubectl exec`.
# Generated paths and keys are listed in terraform/README.md.
#
# Inputs (TF_VAR_* from terraform/secrets.env.age via ../tf):
#   vault_token, github_pat_token, discord_webhook_url,
#   model_watch_webhook_url, opencode_go_api_keys, openrouter_api_key
#
# Requires:
#   - Vault initialised and unsealed
#   - kubectl access to the cluster
#   - secrets.env.age prepared per terraform/README.md
# ============================================================

# ---- Random Password Generators ----

resource "random_password" "authelia_encryption_key" {
  length  = 64
  special = false
}

resource "random_password" "authelia_session_secret" {
  length  = 64
  special = false
}

resource "random_password" "authelia_hmac_secret" {
  length  = 64
  special = false
}

resource "random_password" "authelia_admin_password" {
  length           = 32
  special          = true
  override_special = "!#%&*()-_=+[]{}<>?"
}

resource "random_password" "authelia_guest_password" {
  length  = 12
  special = false
}

resource "random_password" "authelia_grafana_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_endurain_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_bytestash_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_argocd_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "bytestash_jwt_secret" {
  length  = 64
  special = false
}

resource "random_password" "searxng_secret_key" {
  length  = 64
  special = false
}

resource "random_password" "searxng_metrics_password" {
  length  = 32
  special = false
}

resource "random_password" "mlflow_oidc_secret_key" {
  length  = 64
  special = false
}

resource "random_password" "authelia_mlflow_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_openwebui_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "openwebui_secret_key" {
  length  = 64
  special = false
}

resource "random_password" "cnpg_authelia_password" {
  length           = 32
  special          = true
  override_special = "!#%&*()-_=+[]{}<>?"
}

resource "random_password" "endurain_admin_password" {
  length           = 32
  special          = true
  override_special = "!#%&*()-_=+[]{}<>?"
}

resource "random_password" "authelia_grimmory_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_immich_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_karakeep_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "authelia_jellyfin_oidc_plaintext" {
  length  = 64
  special = false
}

resource "random_password" "karakeep_nextauth_secret" {
  length  = 64
  special = false
}

resource "random_password" "karakeep_meili_master_key" {
  length  = 48
  special = false
}

resource "random_password" "grimmory_mariadb_root_password" {
  # alphanumeric: safe for MariaDB entrypoint and JDBC env usage.
  length  = 64
  special = false
}

resource "random_password" "grimmory_mariadb_user_password" {
  length  = 64
  special = false
}

resource "random_password" "grimmory_admin_password" {
  length           = 32
  special          = true
  override_special = "!#%&*()-_=+[]{}<>?"
}

# Endurain application secrets are generated here and stored in Vault, then
# synced into Kubernetes by ESO. Fernet requires 32 url-safe base64-encoded
# bytes (44 chars with padding); fixed-length string generators produce invalid
# keys. The resources below generate the correct key format.
resource "random_bytes" "endurain_fernet_key" {
  length = 32
}

resource "random_bytes" "endurain_secret_key" {
  length = 32
}

locals {
  # `random_bytes` exposes `.base64` directly (standard base64 with
  # '+', '/' and '='). Fernet requires the url-safe alphabet, so swap
  # '+' -> '-' and '/' -> '_'. The trailing '=' padding is preserved
  # and accepted by Fernet.
  endurain_fernet_key_b64 = replace(
    replace(
      random_bytes.endurain_fernet_key.base64,
      "+", "-",
    ),
    "/", "_",
  )
  endurain_secret_key_b64 = replace(
    replace(
      random_bytes.endurain_secret_key.base64,
      "+", "-",
    ),
    "/", "_",
  )

  # Resolve the Vault token — prefer direct vault_token, fall back to vault_token_file
  vault_token_cmd = var.vault_token != "" ? "echo '${var.vault_token}'" : "jq -r '.root_token' ${var.vault_token_file}"
}

# ---- Vault Push: Encryption Key ----

resource "null_resource" "vault_authelia_encryption_key" {
  triggers = {
    value = random_password.authelia_encryption_key.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/encryption-key \
          encryption-key='${random_password.authelia_encryption_key.result}'
      "
    EOT
  }
}

# ---- Vault Push: Session Secret ----

resource "null_resource" "vault_authelia_session_secret" {
  triggers = {
    value = random_password.authelia_session_secret.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/session-secret \
          session-secret='${random_password.authelia_session_secret.result}'
      "
    EOT
  }
}

# ---- Vault Push: HMAC Secret ----

resource "null_resource" "vault_authelia_hmac_secret" {
  triggers = {
    value = random_password.authelia_hmac_secret.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/hmac-secret \
          hmac-secret='${random_password.authelia_hmac_secret.result}'
      "
    EOT
  }
}

# ---- Vault Push: Admin Password (argon2 hashed) ----

resource "null_resource" "vault_authelia_admin_password" {
  triggers = {
    password = random_password.authelia_admin_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      # Authelia 4.39+ requires authentication_backend.file to be configured
      # for the `crypto hash generate` subcommand. Mount a minimal stub config
      # so the CLI loads; the file path is unused by hash generation itself.
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate argon2 \
          --password '${random_password.authelia_admin_password.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (argon2) failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: authelia admin password hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: authelia admin password hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/admin-password \
          hash='$HASH'
      "
    EOT
  }
}

# ---- Vault Push: Guest Password (argon2 hashed) ----

resource "null_resource" "vault_authelia_guest_password" {
  triggers = {
    password = random_password.authelia_guest_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      # Authelia 4.39+ requires authentication_backend.file to be configured
      # for the `crypto hash generate` subcommand. Mount a minimal stub config
      # so the CLI loads; the file path is unused by hash generation itself.
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate argon2 \
          --password '${random_password.authelia_guest_password.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (argon2) for guest failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: authelia guest password hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: authelia guest password hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/guest-password \
          hash='$HASH'
      "
    EOT
  }
}

# ---- Vault Push: Grafana OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_grafana_oidc" {
  triggers = {
    plaintext = random_password.authelia_grafana_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      # Authelia 4.39+ requires authentication_backend.file to be configured
      # for the `crypto hash generate` subcommand. Mount a minimal stub config
      # so the CLI loads; the file path is unused by hash generation itself.
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_grafana_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: grafana OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: grafana OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/grafana-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_grafana_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Endurain OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_endurain_oidc" {
  triggers = {
    plaintext = random_password.authelia_endurain_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      # Authelia 4.39+ requires authentication_backend.file to be configured
      # for the `crypto hash generate` subcommand. Mount a minimal stub config
      # so the CLI loads; the file path is unused by hash generation itself.
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_endurain_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: endurain OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: endurain OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/endurain-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_endurain_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: ByteStash OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_bytestash_oidc" {
  triggers = {
    plaintext = random_password.authelia_bytestash_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_bytestash_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for bytestash failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: bytestash OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: bytestash OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/bytestash-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_bytestash_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: ByteStash JWT Secret ----

resource "null_resource" "vault_bytestash_jwt" {
  triggers = {
    secret = random_password.bytestash_jwt_secret.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/bytestash/jwt \
          secret='${random_password.bytestash_jwt_secret.result}' \
          token-expiry=24h
      "
    EOT
  }
}

# ---- Vault Push: ByteStash OIDC Client Secret ----

resource "null_resource" "vault_bytestash_oidc" {
  triggers = {
    plaintext = random_password.authelia_bytestash_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/bytestash/oidc \
          client-secret-plaintext='${random_password.authelia_bytestash_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: ArgoCD OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_argocd_oidc" {
  triggers = {
    plaintext = random_password.authelia_argocd_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_argocd_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for argocd failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: argocd OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: argocd OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/argocd-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_argocd_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: SearXNG Secret ----

resource "null_resource" "vault_searxng_secret" {
  triggers = {
    secret           = random_password.searxng_secret_key.result
    metrics_password = random_password.searxng_metrics_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/searxng/searxng-secret \
          SECRET='${random_password.searxng_secret_key.result}' \
          METRICS_PASSWORD='${random_password.searxng_metrics_password.result}' \
          METRICS_USERNAME='prometheus'
      "
    EOT
  }
}

# ---- Vault Push: MLflow OIDC Session Secret Key ----

resource "null_resource" "vault_mlflow_oidc_secret_key" {
  triggers = {
    value = random_password.mlflow_oidc_secret_key.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/mlflow/oidc \
          secret-key='${random_password.mlflow_oidc_secret_key.result}'
      "
    EOT
  }
}

# ---- Vault Push: MLflow Authelia OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_mlflow_oidc" {
  triggers = {
    plaintext = random_password.authelia_mlflow_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_mlflow_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for mlflow failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: mlflow OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: mlflow OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/mlflow-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_mlflow_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Open WebUI Authelia OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_openwebui_oidc" {
  triggers = {
    plaintext = random_password.authelia_openwebui_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      # Authelia 4.39+ requires authentication_backend.file to be configured
      # for the `crypto hash generate` subcommand. Mount a minimal stub config
      # so the CLI loads; the file path is unused by hash generation itself.
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_openwebui_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for open-webui failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: open-webui OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: open-webui OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/openwebui-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_openwebui_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Open WebUI WEBUI_SECRET_KEY ----

resource "null_resource" "vault_openwebui_secret_key" {
  triggers = {
    value = random_password.openwebui_secret_key.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/openwebui/secret-key \
          secret-key='${random_password.openwebui_secret_key.result}'
      "
    EOT
  }
}

resource "random_password" "garage_mlflow_access_key_id" {
  length  = 20
  special = false
}

resource "random_password" "garage_mlflow_secret_access_key" {
  length  = 64
  special = false
}

resource "null_resource" "vault_garage_mlflow_creds" {
  triggers = {
    access = random_password.garage_mlflow_access_key_id.result
    secret = random_password.garage_mlflow_secret_access_key.result
  }
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/garage/mlflow-garage-credentials \
          access-key-id='GK${random_password.garage_mlflow_access_key_id.result}' \
          secret-access-key='${random_password.garage_mlflow_secret_access_key.result}'
      "
    EOT
  }
}

# ---- Vault Push: CNPG Authelia Credentials ----

resource "null_resource" "vault_cnpg_authelia_credentials" {
  triggers = {
    password = random_password.cnpg_authelia_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/cnpg/authelia-user-credentials \
          username=authelia \
          password='${random_password.cnpg_authelia_password.result}'
      "
    EOT
  }
}

# ---- Vault Push: Endurain Fernet Key ----

resource "null_resource" "vault_endurain_fernet_key" {
  triggers = {
    value = local.endurain_fernet_key_b64
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/endurain/fernet-key \
          fernet_key='${local.endurain_fernet_key_b64}'
      "
    EOT
  }
}

# ---- Vault Push: Endurain Session Secret Key ----

resource "null_resource" "vault_endurain_secret_key" {
  triggers = {
    value = local.endurain_secret_key_b64
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/endurain/secret-key \
          secret_key='${local.endurain_secret_key_b64}'
      "
    EOT
  }
}

# ---- Vault Push: Endurain Admin Credentials ----

resource "null_resource" "vault_endurain_admin_credentials" {
  triggers = {
    password = random_password.endurain_admin_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/endurain/admin-credentials \
          username='admin' \
          password='${random_password.endurain_admin_password.result}'
      "
    EOT
  }
}

# ---- Vault Push: Renovate GitHub PAT ----

resource "null_resource" "vault_github_pat" {
  triggers = {
    token = var.github_pat_token
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/renovate/github \
          token='${var.github_pat_token}'
      "
    EOT
  }
}

# ---- Vault Push: Alertmanager Discord Webhook ----

resource "null_resource" "vault_alertmanager_discord_webhook" {
  triggers = {
    url = var.discord_webhook_url
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/alertmanager/discord-webhook \
          url='${var.discord_webhook_url}'
      "
    EOT
  }
}

# ---- Vault Push: model-watch Discord Webhook ----

resource "null_resource" "vault_model_watch_webhook" {
  triggers = {
    url = var.model_watch_webhook_url
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/model-watch/webhook-url \
          url='${var.model_watch_webhook_url}'
      "
    EOT
  }
}

# ---- Vault Push: OpenCode Go API Keys for Higress ----
#
# These are intentionally supplied as a bring-your-own list rather than
# generated by Terraform. Key N is stored as api-token-N and referenced by the
# Higress WasmPlugin as
# ${secret.higress-system/higress-opencode-go.api-token-N}.
#
# Keep each key in an independent OpenCode Go usage quota. If the list is
# empty, this resource is skipped so the workspace remains usable before the
# provider is configured. Any blank entry fails validation.
resource "null_resource" "vault_higress_opencode_go" {
  count = length(var.opencode_go_api_keys) == 0 ? 0 : 1

  # Do not persist the raw API keys in Terraform triggers/state. The hash
  # only detects rotation; the values are passed through the provisioner's
  # environment and a temporary stdin payload instead.
  triggers = {
    api_keys_sha256 = sha256(jsonencode(var.opencode_go_api_keys))
  }

  lifecycle {
    precondition {
      condition     = alltrue([for k in var.opencode_go_api_keys : trimspace(k) != ""])
      error_message = "Every entry in opencode_go_api_keys must be non-empty, or leave the list empty to skip Vault provisioning."
    }
  }

  provisioner "local-exec" {
    environment = {
      OPENCODE_GO_API_KEYS_JSON = jsonencode({
        for i, k in var.opencode_go_api_keys : "api-token-${i + 1}" => k
      })
    }

    command = <<-EOT
      set -eu
      TMP_JSON=$(mktemp)
      trap 'rm -f "$TMP_JSON"' EXIT

      # jsonencode already produced valid JSON; write it out verbatim.
      printf '%s' "$OPENCODE_GO_API_KEYS_JSON" > "$TMP_JSON"

      # Send the payload over kubectl exec stdin, then let Vault read it from
      # a short-lived file inside the Vault pod. The raw keys are not present
      # in the kubectl command line or Terraform resource triggers.
      kubectl exec -i ${var.vault_pod} -n ${var.vault_namespace} -- \
        /bin/sh -c 'cat > /tmp/higress-opencode-go.json' < "$TMP_JSON"

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c \
        'export VAULT_TOKEN="$1"; vault kv put ${var.vault_kv_mount}/higress/opencode-go @/tmp/higress-opencode-go.json; rm -f /tmp/higress-opencode-go.json' \
        /bin/sh "$VAULT_TOKEN"
    EOT
  }
}

# ---- Vault Push: OpenRouter API Key for Higress ----
#
# Supplied as a bring-your-own variable rather than generated by Terraform.
# The Higress ai-proxy WasmPlugin references the resulting ESO Secret with
# ${secret.higress-system/higress-openrouter.api-key}.
#
# If the variable is empty, this resource is skipped so the workspace remains
# usable before the provider is configured.
resource "null_resource" "vault_openrouter_api_key" {
  count = trimspace(var.openrouter_api_key) == "" ? 0 : 1

  # Do not persist the raw API key in Terraform triggers/state. The hash only
  # detects rotation; the value is passed through the provisioner's environment
  # and a temporary stdin payload instead.
  triggers = {
    api_key_sha256 = sha256(var.openrouter_api_key)
  }

  provisioner "local-exec" {
    environment = {
      OPENROUTER_API_KEY = var.openrouter_api_key
    }

    command = <<-EOT
      set -eu
      TMP_JSON=$(mktemp)
      trap 'rm -f "$TMP_JSON"' EXIT

      # jq performs JSON escaping; the key never becomes a shell command argument.
      jq -n --arg key "$OPENROUTER_API_KEY" '{"api-key":$key}' > "$TMP_JSON"

      # Send the payload over kubectl exec stdin, then let Vault read it from
      # a short-lived file inside the Vault pod. The raw key is not present
      # in the kubectl command line or Terraform resource triggers.
      kubectl exec -i ${var.vault_pod} -n ${var.vault_namespace} -- \
        /bin/sh -c 'cat > /tmp/openrouter.json' < "$TMP_JSON"

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c \
        'export VAULT_TOKEN="$1"; vault kv put ${var.vault_kv_mount}/higress/openrouter @/tmp/openrouter.json; rm -f /tmp/openrouter.json' \
        /bin/sh "$VAULT_TOKEN"
    EOT
  }
}

# ---- Outputs (plaintext values for reference) ----

output "authelia_admin_password" {
  value     = random_password.authelia_admin_password.result
  sensitive = true
}

output "authelia_guest_password" {
  value     = random_password.authelia_guest_password.result
  sensitive = true
}

output "grafana_oidc_client_secret" {
  value     = random_password.authelia_grafana_oidc_plaintext.result
  sensitive = true
}

output "endurain_oidc_client_secret" {
  value     = random_password.authelia_endurain_oidc_plaintext.result
  sensitive = true
}

output "bytestash_oidc_client_secret" {
  value     = random_password.authelia_bytestash_oidc_plaintext.result
  sensitive = true
}

output "argocd_oidc_client_secret" {
  value     = random_password.authelia_argocd_oidc_plaintext.result
  sensitive = true
}

output "cnpg_authelia_password" {
  value     = random_password.cnpg_authelia_password.result
  sensitive = true
}

output "endurain_fernet_key" {
  value     = local.endurain_fernet_key_b64
  sensitive = true
}

output "endurain_secret_key" {
  value     = local.endurain_secret_key_b64
  sensitive = true
}

output "endurain_admin_password" {
  value     = random_password.endurain_admin_password.result
  sensitive = true
}

output "searxng_secret_key" {
  value     = random_password.searxng_secret_key.result
  sensitive = true
}

output "searxng_metrics_password" {
  value     = random_password.searxng_metrics_password.result
  sensitive = true
}

output "openwebui_oidc_client_secret" {
  value     = random_password.authelia_openwebui_oidc_plaintext.result
  sensitive = true
}

output "openwebui_secret_key" {
  value     = random_password.openwebui_secret_key.result
  sensitive = true
}

# ---- Vault Push: Grimmory OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_grimmory_oidc" {
  triggers = {
    plaintext = random_password.authelia_grimmory_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_grimmory_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for grimmory failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: grimmory OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: grimmory OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/grimmory-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_grimmory_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Grimmory OIDC Client Secret ----

resource "null_resource" "vault_grimmory_oidc" {
  triggers = {
    plaintext = random_password.authelia_grimmory_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/grimmory/oidc \
          client-secret-plaintext='${random_password.authelia_grimmory_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Grimmory MariaDB Credentials ----

resource "null_resource" "vault_grimmory_mariadb" {
  triggers = {
    root_password = random_password.grimmory_mariadb_root_password.result
    user_password = random_password.grimmory_mariadb_user_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/grimmory/mariadb \
          root-password='${random_password.grimmory_mariadb_root_password.result}' \
          user-password='${random_password.grimmory_mariadb_user_password.result}'
      "
    EOT
  }
}

output "grimmory_oidc_client_secret" {
  value     = random_password.authelia_grimmory_oidc_plaintext.result
  sensitive = true
}

# ---- Vault Push: Grimmory Admin Credentials ----

resource "null_resource" "vault_grimmory_admin_credentials" {
  triggers = {
    password = random_password.grimmory_admin_password.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/grimmory/admin-credentials \
          username='admin' \
          password='${random_password.grimmory_admin_password.result}'
      "
    EOT
  }
}

# ---- Vault Push: Immich OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_immich_oidc" {
  triggers = {
    plaintext = random_password.authelia_immich_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_immich_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for immich failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: immich OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: immich OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/immich-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_immich_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Immich OIDC Client Secret ----

resource "null_resource" "vault_immich_oidc" {
  triggers = {
    plaintext = random_password.authelia_immich_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/immich/oidc \
          client-secret-plaintext='${random_password.authelia_immich_oidc_plaintext.result}'
      "
    EOT
  }
}

output "immich_oidc_client_secret" {
  value     = random_password.authelia_immich_oidc_plaintext.result
  sensitive = true
}

# ---- Vault Push: Karakeep OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_karakeep_oidc" {
  triggers = {
    plaintext = random_password.authelia_karakeep_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_karakeep_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for karakeep failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: karakeep OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: karakeep OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/karakeep-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_karakeep_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Karakeep OIDC Client Secret ----

resource "null_resource" "vault_karakeep_oidc" {
  triggers = {
    plaintext = random_password.authelia_karakeep_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/karakeep/oidc \
          client-secret-plaintext='${random_password.authelia_karakeep_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Karakeep App Secrets ----

resource "null_resource" "vault_karakeep_secrets" {
  triggers = {
    nextauth_secret  = random_password.karakeep_nextauth_secret.result
    meili_master_key = random_password.karakeep_meili_master_key.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/karakeep/secrets \
          nextauth-secret='${random_password.karakeep_nextauth_secret.result}' \
          meili-master-key='${random_password.karakeep_meili_master_key.result}'
      "
    EOT
  }
}

output "karakeep_oidc_client_secret" {
  value     = random_password.authelia_karakeep_oidc_plaintext.result
  sensitive = true
}

# ---- Vault Push: Jellyfin OIDC (pbkdf2 hash + plaintext) ----

resource "null_resource" "vault_authelia_jellyfin_oidc" {
  triggers = {
    plaintext = random_password.authelia_jellyfin_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      TMP_CONFIG=$(mktemp)
      trap 'rm -f "$TMP_CONFIG"' EXIT
      cat > "$TMP_CONFIG" <<EOF
      authentication_backend:
        file:
          path: /dev/null
      EOF

      if ! RAW=$(docker run --rm \
          -v "$TMP_CONFIG:/config/configuration.yml:ro" \
          ${var.authelia_docker_image} \
          authelia crypto hash generate pbkdf2 \
          --password '${random_password.authelia_jellyfin_oidc_plaintext.result}' \
          --no-confirm 2>&1); then
        echo "ERROR: authelia crypto hash generate (pbkdf2) for jellyfin failed. Output:" >&2
        echo "$RAW" >&2
        exit 1
      fi
      HASH=$(echo "$RAW" | sed -n 's/^Digest: //p' | tr -d '\r\n ')

      case "$HASH" in
        '$'*) ;;
        *) echo "ERROR: jellyfin OIDC client secret hash invalid. Raw output:" >&2
           echo "$RAW" >&2
           echo "Extracted hash: '$HASH'" >&2
           exit 1 ;;
      esac
      if echo "$HASH" | grep -q ' '; then
        echo "ERROR: jellyfin OIDC client secret hash contains whitespace: $HASH" >&2
        exit 1
      fi

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/authelia/jellyfin-oidc \
          client-secret-hash='$HASH' \
          client-secret-plaintext='${random_password.authelia_jellyfin_oidc_plaintext.result}'
      "
    EOT
  }
}

# ---- Vault Push: Jellyfin OIDC Client Secret ----

resource "null_resource" "vault_jellyfin_oidc" {
  triggers = {
    plaintext = random_password.authelia_jellyfin_oidc_plaintext.result
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c "
        export VAULT_TOKEN='$VAULT_TOKEN'
        vault kv put ${var.vault_kv_mount}/jellyfin/oidc \
          client-secret-plaintext='${random_password.authelia_jellyfin_oidc_plaintext.result}'
      "
    EOT
  }
}

output "jellyfin_oidc_client_secret" {
  value     = random_password.authelia_jellyfin_oidc_plaintext.result
  sensitive = true
}
