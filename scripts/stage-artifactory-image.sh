#!/usr/bin/env bash
set -euo pipefail

DEST="${1:?Usage: stage-artifactory-image.sh <destination-directory>}"
ROOT="${GITHUB_WORKSPACE:-$(cd "$(dirname "$0")/.." && pwd)}"

rm -rf "$DEST"
mkdir -p "$DEST"

rsync -a --delete \
  --exclude='/.git/' \
  --exclude='/.github/' \
  --exclude='/.jfrog/' \
  --exclude='/.ai/' \
  --exclude='/.claude/' \
  --exclude='/.codeium/' \
  --exclude='/.continue/' \
  --exclude='/.cursor/' \
  --exclude='/.junie/' \
  --exclude='/coverage/' \
  --exclude='/cypress/' \
  --exclude='/test/' \
  --exclude='/rsn/' \
  --exclude='/terraform/' \
  --exclude='/vagrant/' \
  --exclude='/screenshots/' \
  --exclude='/monitoring/' \
  --exclude='/frontend/node_modules/' \
  --exclude='/frontend/.angular/' \
  --exclude='/frontend/coverage/' \
  --exclude='/frontend/cypress/' \
  --exclude='/frontend/src/assets/' \
  --exclude='/.npmrc' \
  --exclude='/bom.json' \
  "$ROOT/" "$DEST/"

# The upstream .dockerignore drops build output and node_modules; they are already prepared by npm/JFrog.
cat > "$DEST/.dockerignore" <<'EOF'
.git
.github
EOF

mkdir -p "$DEST/logs"
rm -f "$DEST/ftp/legal.md"
find "$DEST/i18n" -maxdepth 1 -type f -name '*.json' -delete 2>/dev/null || true
