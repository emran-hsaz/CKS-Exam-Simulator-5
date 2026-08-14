#!/bin/bash
# 'q <n>' wrapper -> ./cks q <n>
# Works as './q 2' or, after 'export PATH="$PWD:$PATH"', simply 'q 2'.
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${1:-}" ]; then
  echo "Usage: q <question-number 1-16>" >&2
  exit 1
fi
case "$1" in
  ''|*[!0-9]*) echo "Error: '$1' is not a question number (use 1-16)." >&2; exit 1 ;;
esac
if [ "$1" -lt 1 ] || [ "$1" -gt 16 ]; then
  echo "Error: question $1 out of range (1-16)." >&2; exit 1
fi
exec "$DIR/cks" q "$1"
