#!/usr/bin/env bash

set -euo pipefail

# Reset the local Supabase database and recreate containers so init SQL runs.
#
# Usage:
#   ./reset.sh                # interactive confirmation
#   ./reset.sh --no-prompt    # skip confirmation prompt
#   ./reset.sh --purge-frontend-cache   # also remove frontend build caches (named volumes)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

NO_PROMPT=false
PURGE_FRONTEND_CACHE=false
for arg in "$@"; do
  case "$arg" in
    --no-prompt) NO_PROMPT=true ;;
    --purge-frontend-cache) PURGE_FRONTEND_CACHE=true ;;
    *) echo "Unknown option: $arg" ; exit 2 ;;
  esac
done

confirm() {
  if $NO_PROMPT; then
    return 0
  fi
  echo "WARNING: This will remove containers, volumes, and wipe Postgres data (fresh init)."
  read -r -p "Proceed? [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]]
}

if ! confirm; then
  echo "Cancelled"
  exit 1
fi

echo "Stopping and removing containers (and named volumes declared in compose)..."
docker compose down -v --remove-orphans || true

DB_DATA_DIR="$SCRIPT_DIR/supabase/volumes/db/data"
if [ -d "$DB_DATA_DIR" ]; then
  echo "Wiping Postgres PGDATA bind mount: $DB_DATA_DIR"
  # Use a root container to avoid host permission issues.
  docker run --rm -v "$SCRIPT_DIR/supabase/volumes/db:/work" alpine:3.19 \
    sh -c "rm -rf /work/data/* /work/data/.[!.]* /work/data/..?* 2>/dev/null || true"
else
  echo "PGDATA directory not found (already clean): $DB_DATA_DIR"
fi

if $PURGE_FRONTEND_CACHE; then
  echo "Removing frontend build caches (named volumes) if present..."
  docker volume ls -q | grep -E 'frontend-(node-modules|next)$' | xargs -r docker volume rm -f || true
fi

echo "Starting stack..."
docker compose up -d

echo "Waiting for supabase-db to become healthy..."
for i in {1..60}; do
  status=$(docker inspect -f '{{.State.Health.Status}}' supabase-db 2>/dev/null || echo "")
  if [ "$status" = "healthy" ]; then
    echo "Database is healthy"
    break
  fi
  if [ "$i" -eq 60 ]; then
    echo "Timed out waiting for supabase-db health." >&2
    exit 1
  fi
  sleep 2
done

echo "Stack status:"
docker compose ps

echo "Done. Fresh init SQL has been applied."


