locals {
  environment_variables = {
    JF_HOST                 = trimspace(var.jf_host)
    JF_HOST_CLI             = trimspace(var.jf_host_cli)
    IAP_USE_WIF             = tostring(var.iap_use_wif)
    GCP_PROJECT_ID          = trimspace(var.gcp_project_id)
    IAP_OAUTH_CLIENT_ID     = trimspace(var.iap_oauth_client_id)
    JFROG_PROJECT           = trimspace(var.jfrog_project)
    DOCKER_DEV_REPO         = trimspace(var.docker_dev_repo)
    JF_DOCKER_USERNAME      = trimspace(var.jf_docker_username)
    JFROG_URL               = trimspace(var.jfrog_url)
    NPM_DEV_REPO_RESOLVE    = trimspace(var.npm_dev_repo_resolve)
  }

  configured_environment_variables = {
    for name, value in local.environment_variables : name => value
    if name == "IAP_USE_WIF" || value != ""
  }
}

resource "github_repository_environment" "artifactory" {
  repository  = var.repository_name
  environment = var.environment_name
}

resource "github_actions_environment_variable" "artifactory" {
  for_each = local.configured_environment_variables

  repository    = var.repository_name
  environment   = github_repository_environment.artifactory.environment
  variable_name = each.key
  value         = each.value
}
