#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TFVARS="${SCRIPT_DIR}/terraform.tfvars"

if [[ ! -f "$TFVARS" ]]; then
  echo "Create terraform/terraform.tfvars from terraform.tfvars.example and fill it in first." >&2
  exit 1
fi

command -v terraform >/dev/null || { echo "Install Terraform first." >&2; exit 1; }
command -v gh >/dev/null || { echo "Install GitHub CLI (gh) first." >&2; exit 1; }
gh auth status >/dev/null || { echo "Authenticate with 'gh auth login' first." >&2; exit 1; }

terraform -chdir="$SCRIPT_DIR" init
terraform -chdir="$SCRIPT_DIR" apply -var-file="$TFVARS"

echo
echo "Terraform created/updated the environment and variables."
"${SCRIPT_DIR}/set-secrets.sh"
