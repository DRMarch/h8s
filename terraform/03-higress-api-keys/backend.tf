# Common S3 backend settings are in ../backend.hcl, passed by ../tf on `init`.
# B2 lacks S3 conditional writes; run only one plan/apply at a time.
terraform {
  backend "s3" {
    key = "03-higress-api-keys/terraform.tfstate"
  }
}
