# ---- Vault Push: Backblaze B2 ----

locals {
  longhorn_b2_access_key_id     = trimspace(var.longhorn_b2_access_key_id)
  longhorn_b2_secret_access_key = trimspace(var.longhorn_b2_secret_access_key)
  longhorn_b2_placeholder       = ["", "CHANGEME"]

  vault_raft_snapshot_policy = <<-EOT
    path "sys/storage/raft/snapshot" {
      capabilities = ["read"]
    }
  EOT
}

resource "null_resource" "vault_longhorn_b2" {
  count = (
    contains(local.longhorn_b2_placeholder, local.longhorn_b2_access_key_id) &&
    contains(local.longhorn_b2_placeholder, local.longhorn_b2_secret_access_key)
  ) ? 0 : 1

  triggers = {
    access_key_id_sha256     = sha256(local.longhorn_b2_access_key_id)
    secret_access_key_sha256 = sha256(local.longhorn_b2_secret_access_key)
  }

  lifecycle {
    precondition {
      condition = (
        (local.longhorn_b2_access_key_id == "" || local.longhorn_b2_access_key_id == "CHANGEME") &&
        (local.longhorn_b2_secret_access_key == "" || local.longhorn_b2_secret_access_key == "CHANGEME")
        ) || (
        local.longhorn_b2_access_key_id != "" && local.longhorn_b2_access_key_id != "CHANGEME" &&
        local.longhorn_b2_secret_access_key != "" && local.longhorn_b2_secret_access_key != "CHANGEME"
      )
      error_message = "Set both longhorn_b2_access_key_id and longhorn_b2_secret_access_key, or leave both empty/CHANGEME to skip Vault provisioning."
    }
  }

  provisioner "local-exec" {
    environment = {
      LONGHORN_B2_ACCESS_KEY_ID     = local.longhorn_b2_access_key_id
      LONGHORN_B2_SECRET_ACCESS_KEY = local.longhorn_b2_secret_access_key
    }

    command = <<-EOT
      set -eu
      TMP_JSON=$(mktemp)
      trap 'rm -f "$TMP_JSON"' EXIT

      jq -n \
        --arg id "$LONGHORN_B2_ACCESS_KEY_ID" \
        --arg secret "$LONGHORN_B2_SECRET_ACCESS_KEY" \
        --arg endpoint "https://s3.eu-central-003.backblazeb2.com" \
        '{"AWS_ACCESS_KEY_ID": $id, "AWS_SECRET_ACCESS_KEY": $secret, "AWS_ENDPOINTS": $endpoint}' \
        > "$TMP_JSON"

      kubectl exec -i ${var.vault_pod} -n ${var.vault_namespace} -- \
        /bin/sh -c 'cat > /tmp/longhorn-b2.json' < "$TMP_JSON"

      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c \
        'export VAULT_TOKEN="$1"; vault kv put ${var.vault_kv_mount}/longhorn/b2 @/tmp/longhorn-b2.json; rm -f /tmp/longhorn-b2.json' \
        /bin/sh "$VAULT_TOKEN"
    EOT
  }
}

# ---- Vault Raft snapshot auth ----

resource "null_resource" "vault_raft_snapshot_auth" {
  triggers = {
    policy_sha256 = sha256(local.vault_raft_snapshot_policy)
    role_name     = "vault-snapshot"
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -eu
      VAULT_TOKEN=$(${local.vault_token_cmd})
      kubectl exec -i ${var.vault_pod} -n ${var.vault_namespace} -- \
        /bin/sh -c 'export VAULT_TOKEN="$1"; vault policy write vault-raft-snapshot -' \
        /bin/sh "$VAULT_TOKEN" <<'POLICY'
      path "sys/storage/raft/snapshot" {
        capabilities = ["read"]
      }
      POLICY

      kubectl exec ${var.vault_pod} -n ${var.vault_namespace} -- /bin/sh -c \
        'export VAULT_TOKEN="$1"; vault write auth/kubernetes/role/vault-snapshot \
          bound_service_account_names=vault-snapshot \
          bound_service_account_namespaces=${var.vault_namespace} \
          audience=vault \
          token_policies=vault-raft-snapshot \
          token_ttl=10m' \
        /bin/sh "$VAULT_TOKEN"
    EOT
  }
}
