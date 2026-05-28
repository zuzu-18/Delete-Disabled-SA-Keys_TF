#!/usr/bin/env bash

set -euo pipefail

PROJECT_ID="${PROJECT_ID:?PROJECT_ID is required}"
DRY_RUN="${DRY_RUN:-true}"
INCLUDE_SERVICE_ACCOUNT_REGEX="${INCLUDE_SERVICE_ACCOUNT_REGEX:-.*}"
EXCLUDE_SERVICE_ACCOUNT_REGEX="${EXCLUDE_SERVICE_ACCOUNT_REGEX:-}"
LOG_FILE="${LOG_FILE:-logs/deleted_keys.log}"

mkdir -p "$(dirname "$LOG_FILE")"

timestamp() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

log() {
  local message="$1"
  printf '%s %s\n' "$(timestamp)" "$message" | tee -a "$LOG_FILE"
}

require_binary() {
  local bin="$1"
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "Required binary not found: $bin" >&2
    exit 1
  fi
}

require_binary gcloud

if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q .; then
  echo "No active gcloud account found. Run: gcloud auth login" >&2
  exit 1
fi

gcloud projects describe "$PROJECT_ID" >/dev/null 2>&1 || {
  echo "Unable to access project: $PROJECT_ID" >&2
  exit 1
}

log "START project=${PROJECT_ID} dry_run=${DRY_RUN}"

mapfile -t service_accounts < <(
  gcloud iam service-accounts list \
    --project "$PROJECT_ID" \
    --filter="disabled=true" \
    --format="value(email)" | \
  awk 'NF' | \
  {
    grep -E "$INCLUDE_SERVICE_ACCOUNT_REGEX" || true
  } | \
  {
    if [[ -n "$EXCLUDE_SERVICE_ACCOUNT_REGEX" ]]; then
      grep -Ev "$EXCLUDE_SERVICE_ACCOUNT_REGEX" || true
    else
      cat
    fi
  }
)

if (( ${#service_accounts[@]} == 0 )); then
  log "NO_DISABLED_SERVICE_ACCOUNTS_FOUND"
  exit 0
fi

deleted_count=0
failed_count=0
skipped_count=0

for sa in "${service_accounts[@]}"; do
  log "PROCESSING service_account=${sa}"

  mapfile -t key_ids < <(
    gcloud iam service-accounts keys list \
      --iam-account="$sa" \
      --project "$PROJECT_ID" \
      --managed-by=user \
      --format="value(name)" | \
    awk -F/ 'NF {print $NF}'
  )

  if (( ${#key_ids[@]} == 0 )); then
    log "NO_USER_MANAGED_KEYS service_account=${sa}"
    continue
  fi

  for key_id in "${key_ids[@]}"; do
    if [[ "$DRY_RUN" == "true" ]]; then
      log "DRY_RUN service_account=${sa} key_id=${key_id}"
      skipped_count=$((skipped_count + 1))
      continue
    fi

    if gcloud iam service-accounts keys delete "$key_id" \
      --iam-account="$sa" \
      --project "$PROJECT_ID" \
      --quiet >/dev/null; then
      log "DELETED service_account=${sa} key_id=${key_id}"
      deleted_count=$((deleted_count + 1))
    else
      log "FAILED service_account=${sa} key_id=${key_id}"
      failed_count=$((failed_count + 1))
    fi
  done
done

log "SUMMARY deleted=${deleted_count} dry_run_matches=${skipped_count} failed=${failed_count}"

if (( failed_count > 0 )); then
  exit 1
fi
