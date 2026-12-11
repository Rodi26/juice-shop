variable "github_owner" {
  description = "GitHub account or organization that owns the repository."
  type        = string
  default     = "Rodi26"
}

variable "repository_name" {
  description = "Repository name (not owner/name)."
  type        = string
  default     = "juice-shop"
}

variable "environment_name" {
  description = "GitHub Actions environment to create."
  type        = string
  default     = "artifactory"
}

variable "iap_use_wif" {
  description = "Use Google Workload Identity Federation and IAP for Artifactory."
  type        = bool
  default     = false
}

variable "jf_host" {
  description = "Public Artifactory/IAP hostname, without scheme or path."
  type        = string

  validation {
    condition     = trimspace(var.jf_host) != ""
    error_message = "jf_host is required."
  }
}

variable "jf_host_cli" {
  description = "Optional split-DNS hostname used by JFrog CLI and Docker."
  type        = string
  default     = ""
}

variable "gcp_project_id" {
  description = "GCP project ID used for IAP WIF; required when iap_use_wif is true."
  type        = string
  default     = ""

  validation {
    condition     = !var.iap_use_wif || trimspace(var.gcp_project_id) != ""
    error_message = "gcp_project_id is required when iap_use_wif is true."
  }
}

variable "iap_oauth_client_id" {
  description = "IAP OAuth client ID/audience; required when iap_use_wif is true."
  type        = string
  default     = ""

  validation {
    condition     = !var.iap_use_wif || trimspace(var.iap_oauth_client_id) != ""
    error_message = "iap_oauth_client_id is required when iap_use_wif is true."
  }
}

variable "jfrog_project" {
  description = "JFrog Project key used by the GitHub Actions workflow."
  type        = string

  validation {
    condition     = trimspace(var.jfrog_project) != ""
    error_message = "jfrog_project is required."
  }
}

variable "docker_dev_repo" {
  description = "Artifactory Docker repository key used for image publication."
  type        = string

  validation {
    condition     = trimspace(var.docker_dev_repo) != ""
    error_message = "docker_dev_repo is required."
  }
}

variable "jf_docker_username" {
  description = "Optional Artifactory username for Docker authentication. If empty, the workflow queries the current user API."
  type        = string
  default     = ""
}

variable "jfrog_url" {
  description = "Optional fallback Artifactory base URL."
  type        = string
  default     = ""
}

variable "npm_dev_repo_resolve" {
  description = "Artifactory npm virtual repository key used to resolve packages."
  type        = string

  validation {
    condition     = trimspace(var.npm_dev_repo_resolve) != ""
    error_message = "npm_dev_repo_resolve is required."
  }
}
