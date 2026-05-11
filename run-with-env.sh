#!/bin/bash
set -e

# Load .env if present (same file docker compose interpolates from)
ENV_FILE="$(dirname "$0")/.env"
if [ -f "$ENV_FILE" ]; then
    set -a
    . "$ENV_FILE"
    set +a
fi

CLAUDE_CREDENTIALS_FILE="${CLAUDE_CREDENTIALS_FILE:-$HOME/.claude/.credentials.json}"
if [ -f "$CLAUDE_CREDENTIALS_FILE" ]; then
    export CLAUDE_CREDENTIALS="$(cat "$CLAUDE_CREDENTIALS_FILE")"
fi

exec "$@"
