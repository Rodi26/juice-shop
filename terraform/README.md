# Provision the GitHub Actions Artifactory environment

This Terraform configuration creates the `artifactory` GitHub Actions environment for `Rodi26/juice-shop` and sets the workflow variables used by `.github/workflows/jfrog-artifactory.yml`.

It manages the environment and non-secret variables with Terraform. It writes GitHub Actions secrets through GitHub CLI's encrypted input path instead of putting secret values in `terraform.tfvars` or Terraform state. The GitHub Terraform provider marks secret inputs as sensitive but still records plaintext secret values in state, so this setup deliberately avoids managing secrets as Terraform resources.

## Prerequisites

- Terraform 1.9 or later.
- GitHub CLI (`gh`) authenticated to the account that can administer this repository and its Actions environments.
- Permission to create/update repository environments and Actions variables.
- The Artifactory and optional IAP/WIF settings from the `artifactory` environment in `Rodi26/WebGoat`.

The Terraform provider authenticates through the GitHub CLI session when `GITHUB_TOKEN` is not set. The secrets script uses the same `gh auth login` session.

## Configure and run

From this directory:

```sh
cp terraform.tfvars.example terraform.tfvars
```

Complete `terraform.tfvars` with the Artifactory values. Do not put secret values in this file. Then run:

```sh
./setup.sh
```

The script initializes Terraform, shows the Terraform plan, asks for confirmation before applying the environment and variables, then prompts for secrets without echoing them.

## Variables provisioned

- `JF_HOST`, `JF_HOST_CLI`
- `IAP_USE_WIF`, `GCP_PROJECT_ID`, `IAP_OAUTH_CLIENT_ID`
- `JFROG_PROJECT`
- `DOCKER_DEV_REPO`, `JF_DOCKER_USERNAME`
- `JFROG_URL`
- `NPM_DEV_REPO_RESOLVE`

Empty optional values are omitted from GitHub Actions variables. The boolean `IAP_USE_WIF` is always set as the string `true` or `false`.

## Secrets entered by the script

- Always: `JF_ACCESS_TOKEN`
- Direct Artifactory connection: `JF_URL`
- When `iap_use_wif = true`: `WORKLOAD_IDENTITY_PROVIDER` and `GCP_WIF_SERVICE_ACCOUNT`

The script sends each secret directly to the selected GitHub environment using `gh secret set`. Secret values are not stored in Terraform state or in the repository. If the connection mode changes later, update the corresponding GitHub secrets as needed.

## State and local files

Terraform state is stored locally in this directory by default. It contains the environment and variable values, but not the GitHub Actions secret values. Keep the state file private and do not commit it. The local `.gitignore` excludes state, plans, provider downloads, and `terraform.tfvars`.
