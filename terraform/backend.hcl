# Shared OpenTofu S3 backend settings, passed by ../tf on `init`.
# Each workspace's backend.tf supplies only its state key.
bucket = "h8s-tfstate"
region = "eu-central-003"

endpoints = {
  s3 = "https://s3.eu-central-003.backblazeb2.com"
}

skip_credentials_validation = true
skip_metadata_api_check     = true
skip_region_validation      = true
skip_requesting_account_id  = true
skip_s3_checksum            = true
