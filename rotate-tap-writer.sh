#!/usr/bin/env bash
# Rotate or inspect the TAP_WRITER Actions secret across all repositories
# listed in repos.txt.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_LIST="${REPO_LIST:-$SCRIPT_DIR/repos.txt}"
SECRET_NAME="TAP_WRITER"

usage() {
  cat <<'EOF'
Usage:
  ./rotate-tap-writer.sh [--check | --dry-run]

Options:
  --check     Show current TAP_WRITER secret status for every repo in repos.txt
  --dry-run   Print target repositories without modifying any secrets
  -h, --help  Show this help message

By default, prompts securely for the new token (or reads it from stdin when piped)
and updates TAP_WRITER in every repository listed in repos.txt.
The token is never passed as a command-line argument.
EOF
}

mode="rotate"
while [ $# -gt 0 ]; do
  case "$1" in
    --check)
      mode="check"
      shift
      ;;
    --dry-run)
      mode="dry-run"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if ! command -v gh >/dev/null 2>&1; then
  echo "Error: gh CLI is required. Install it with: brew install gh" >&2
  exit 1
fi

if [ ! -f "$REPO_LIST" ]; then
  echo "Error: repo list not found: $REPO_LIST" >&2
  exit 1
fi

repos=()
while IFS= read -r line || [ -n "$line" ]; do
  trimmed="${line%%#*}"
  trimmed="$(printf '%s' "$trimmed" | awk '{$1=$1; print}')"
  if [ -n "$trimmed" ]; then
    repos+=("$trimmed")
  fi
done < "$REPO_LIST"

if [ ${#repos[@]} -eq 0 ]; then
  echo "Error: no repositories listed in $REPO_LIST" >&2
  exit 1
fi

if [ "$mode" = "check" ]; then
  for repo in "${repos[@]}"; do
    echo "==> $repo"
    updated="$(gh secret list --repo "$repo" --json name,updatedAt --jq ".[] | select(.name == \"$SECRET_NAME\") | .updatedAt")"
    if [ -n "$updated" ]; then
      echo "    $SECRET_NAME: set (updated $updated)"
    else
      echo "    $SECRET_NAME: MISSING"
    fi
  done
  exit 0
fi

if [ "$mode" = "dry-run" ]; then
  echo "Dry run — would update $SECRET_NAME in:"
  for repo in "${repos[@]}"; do
    echo "  - $repo"
  done
  exit 0
fi

token=""
if [ -t 0 ]; then
  printf 'Enter new %s Fine-grained PAT (input hidden): ' "$SECRET_NAME" >&2
  IFS= read -r -s token
  printf '\n' >&2
else
  IFS= read -r token
fi

if [ -z "$token" ]; then
  echo "Error: token cannot be empty." >&2
  exit 1
fi

failed=0
for repo in "${repos[@]}"; do
  printf 'Updating %s in %s ... ' "$SECRET_NAME" "$repo"
  if printf '%s' "$token" | gh secret set "$SECRET_NAME" --repo "$repo"; then
    echo "OK"
  else
    echo "FAILED" >&2
    failed=1
  fi
done

unset token
exit "$failed"
