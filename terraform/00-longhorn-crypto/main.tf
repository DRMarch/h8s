resource "null_resource" "longhorn_crypto" {
  triggers = {
    key_sha256 = sha256(var.longhorn_luks_key)
    name       = "longhorn-crypto"
    namespace  = "longhorn-system"
  }

  provisioner "local-exec" {
    interpreter = ["/bin/bash", "-c"]
    environment = {
      LONGHORN_LUKS_KEY = var.longhorn_luks_key
    }
    command = <<-EOT
      set -euo pipefail
      if ! command -v kubectl >/dev/null 2>&1; then
        echo "longhorn-crypto: kubectl not found — run inside 'devbox shell' first" >&2
        exit 1
      fi
      kubectl -n longhorn-system create secret generic longhorn-crypto \
        --type=Opaque \
        --from-literal=CRYPTO_KEY_PROVIDER=secret \
        --from-literal=CRYPTO_KEY_VALUE="$LONGHORN_LUKS_KEY" \
        --from-literal=CRYPTO_KEY_CIPHER=aes-xts-plain64 \
        --from-literal=CRYPTO_KEY_HASH=sha256 \
        --from-literal=CRYPTO_KEY_SIZE=256 \
        --from-literal=CRYPTO_PBKDF=argon2i \
        --from-literal=CRYPTO_PBKDF_FORCE_ITERATIONS=200000 \
        --from-literal=CRYPTO_PBKDF_MEMORY=0 \
        --dry-run=client -o yaml | kubectl apply -f -
    EOT
  }
}
