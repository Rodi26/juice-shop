#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

command -v gh >/dev/null || { echo "Install GitHub CLI (gh) first." >&2; exit 1; }
gh auth status >/dev/null || { echo "Authenticate with 'gh auth login' first." >&2; exit 1; }

REPOSITORY="$(terraform -chdir="$SCRIPT_DIR" output -raw github_repository)"
ENVIRONMENT="$(terraform -chdir="$SCRIPT_DIR" output -raw environment_name)"
USE_IAP="$(terraform -chdir="$SCRIPT_DIR" output -raw iap_use_wif)"

set_secret() {
  local name="$1"
  local required="$2"
  local value

  read -r -s -p "Enter ${name}: " value
  printf '\n'
  if [[ -z "$value" ]]; then
    if [[ "$required" == "true" ]]; then
      echo "${name} is required." >&2
      exit 1
    fi
    echo "Skipped ${name}."
    return
  fi

  printf '%s' "$value" | gh secret set "$name" --env "$ENVIRONMENT" --repo "$REPOSITORY"
  unset value
  echo "Updated ${name} in environment ${ENVIRONMENT}."
}

echo "GitHub repository: ${REPOSITORY}"
echo "Environment: ${ENVIRONMENT}"
echo "Secret values are entered silently and sent directly to GitHub; they are not added to Terraform state."

set_secret JF_ACCESS_TOKEN true

if [[ "$USE_IAP" == "true" ]]; then
  set_secret WORKLOAD_IDENTITY_PROVIDER true
  set_secret GCP_WIF_SERVICE_ACCOUNT true
else
  set_secret JF_URL true
fi
