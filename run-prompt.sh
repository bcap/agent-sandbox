#!/bin/bash
set -e

# Run a single Claude Code prompt headlessly inside the sandbox container.
# Usage: ./run-prompt.sh [claude flags...] <prompt-text | @path/to/file>
# Prompt must be the LAST argument. @file is resolved on the host.
# All other arguments are forwarded to `claude -p` inside the container.

usage() {
    echo "usage: $0 [claude flags...] <prompt-text | @path/to/file>" >&2
    exit 2
}

[ $# -ge 1 ] || usage

# Last arg = prompt; everything before = flags forwarded to claude
ARGS=("$@")
LAST_IDX=$((${#ARGS[@]} - 1))
ARG="${ARGS[$LAST_IDX]}"
FLAGS=("${ARGS[@]:0:$LAST_IDX}")

if [ "${ARG#@}" != "$ARG" ]; then
    FILE="${ARG#@}"
    if [ ! -r "$FILE" ]; then
        echo "prompt file not readable: $FILE" >&2
        exit 2
    fi
    PROMPT="$(cat "$FILE")"
else
    PROMPT="$ARG"
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec "$SCRIPT_DIR/run-with-env.sh" docker compose run --rm --no-deps -T sandbox prompt "${FLAGS[@]}" "$PROMPT" < /dev/null
