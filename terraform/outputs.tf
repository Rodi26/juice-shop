output "github_repository" {
  description = "Repository configured by this Terraform project."
  value       = "${var.github_owner}/${var.repository_name}"
}

output "environment_name" {
  description = "GitHub Actions environment created by Terraform."
  value       = github_repository_environment.artifactory.environment
}

output "iap_use_wif" {
  description = "Whether the workflow uses IAP and WIF."
  value       = var.iap_use_wif
}
