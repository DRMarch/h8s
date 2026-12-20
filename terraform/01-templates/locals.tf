locals {
  project_root              = "../.."
  kubernetes_domain_escaped = replace(var.kubernetes_domain, ".", "\\.")
}