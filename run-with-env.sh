#!/bin/bash

export CLAUDE_CREDENTIALS="$(cat ~/.claude/.credentials.json)"

$*
