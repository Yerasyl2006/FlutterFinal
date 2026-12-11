#!/usr/bin/env sh
set -eu
bad=$(grep -rl 'package:http' lib/ 2>/dev/null | grep -v '^lib/core/api/' | grep -v '_repository\.dart$' || true)
if [ -n "$bad" ]; then printf '%s\n' "$bad"; exit 1; fi
bad=$(grep -rl 'Http[A-Za-z]*Repository' lib/features/*/presentation/ 2>/dev/null || true)
if [ -n "$bad" ]; then printf '%s\n' "$bad"; exit 1; fi
