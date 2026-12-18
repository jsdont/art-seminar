#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
violations=$(
  grep -rl 'package:http' lib | grep -vE '(^lib/core/api/|_repository\.dart$)' || :
  grep -rl 'package:flutter/material' lib | grep -E '(^lib/core/api/|_model\.dart$|_repository\.dart$)' || :
)
if [ -n "$violations" ]; then
  printf '%s\n' "$violations"
  exit 1
fi
