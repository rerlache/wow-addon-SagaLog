#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 4 || $1 != -X || $2 != -r || $3 != *.zip ]]; then
  echo "Unexpected packager zip invocation." >&2
  exit 1
fi
archive=$3
if ! "${SAGALOG_REAL_ZIP:?}" "$@"; then
  rm -f -- "$archive"
  exit 1
fi
if ! pwsh -NoProfile -File "$GITHUB_WORKSPACE/scripts/ValidatePackage.ps1" -Archive "$archive"; then
  rm -f -- "$archive"
  exit 1
fi
