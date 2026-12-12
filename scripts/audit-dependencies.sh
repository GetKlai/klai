#!/usr/bin/env bash
set -euo pipefail

# Public logs identify the check to rerun locally, never advisory details.
git ls-files -z -- 'uv.lock' '*/uv.lock' 'package-lock.json' '*/package-lock.json' | (
  count=0
  failed=0
  while IFS= read -r -d '' lock; do
    count=$((count + 1))
    case "$lock" in
      *package-lock.json) audit=(npm audit --package-lock-only --include=dev --audit-level=high) ;;
      *uv.lock) audit=(uv audit --frozen) ;;
    esac
    if [[ "$lock" == klai-knowledge-ingest/uv.lock ]]; then
      # Match the ingestion CI exceptions only while no fix exists.
      audit+=(--ignore-until-fixed PYSEC-2026-2447 --ignore-until-fixed PYSEC-2026-3046)
    fi
    if ! (cd "$(dirname "$lock")" && "${audit[@]}") >/dev/null 2>&1; then
      printf 'Dependency check failed for %s\n' "$lock"
      failed=1
    fi
  done
  printf 'Checked %d lock files\n' "$count"
  (( count > 0 && failed == 0 ))
)
