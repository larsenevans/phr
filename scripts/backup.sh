#!/bin/bash
# ── backup.sh ─────────────────────────────────────────────────────────────
# Daily automated backup: MariaDB dump + wp-content → compressed archive
# Cron example: 0 3 * * * /opt/blueprintpharm/scripts/backup.sh >> /var/log/pharm-backup.log 2>&1
# ─────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${PROJECT_DIR}/backups"
DATE=$(date +%Y-%m-%d_%H-%M-%S)
BACKUP_NAME="blueprintpharm_${DATE}"
KEEP_DAYS=7

# Load .env
if [ -f "${PROJECT_DIR}/.env" ]; then
  export $(grep -v '^#' "${PROJECT_DIR}/.env" | xargs)
fi

echo "[$(date)] ── Starting backup: ${BACKUP_NAME}"

mkdir -p "${BACKUP_DIR}"

# ── 1. Dump MariaDB ───────────────────────────────────────────────────────
echo "[$(date)] Dumping database..."
docker exec pharm_db mysqldump \
  -u root -p"${MYSQL_ROOT_PASSWORD}" \
  --single-transaction \
  --routines \
  --triggers \
  "${MYSQL_DATABASE}" \
  > "${BACKUP_DIR}/${BACKUP_NAME}.sql"

echo "[$(date)] Database dump: OK ($(du -sh "${BACKUP_DIR}/${BACKUP_NAME}.sql" | cut -f1))"

# ── 2. Archive wp-content (excluding cache & uploads thumbnails) ──────────
echo "[$(date)] Archiving wp-content..."
tar -czf "${BACKUP_DIR}/${BACKUP_NAME}_content.tar.gz" \
  --exclude='wp-content/cache' \
  --exclude='wp-content/wpo-cache' \
  --exclude='wp-content/litespeed' \
  --exclude='wp-content/uploads/*/*' \
  -C "${PROJECT_DIR}" \
  wp-content

echo "[$(date)] wp-content archive: OK ($(du -sh "${BACKUP_DIR}/${BACKUP_NAME}_content.tar.gz" | cut -f1))"

# ── 3. Combine into single archive ────────────────────────────────────────
tar -czf "${BACKUP_DIR}/${BACKUP_NAME}_full.tar.gz" \
  -C "${BACKUP_DIR}" \
  "${BACKUP_NAME}.sql" \
  "${BACKUP_NAME}_content.tar.gz"

# Clean up intermediate files
rm "${BACKUP_DIR}/${BACKUP_NAME}.sql" "${BACKUP_DIR}/${BACKUP_NAME}_content.tar.gz"
echo "[$(date)] Full backup: ${BACKUP_DIR}/${BACKUP_NAME}_full.tar.gz ($(du -sh "${BACKUP_DIR}/${BACKUP_NAME}_full.tar.gz" | cut -f1))"

# ── 4. Upload to S3 (optional) ────────────────────────────────────────────
if [ -n "${S3_BUCKET:-}" ] && [ -n "${S3_ACCESS_KEY:-}" ]; then
  echo "[$(date)] Uploading to S3: s3://${S3_BUCKET}/backups/${BACKUP_NAME}_full.tar.gz"
  AWS_ACCESS_KEY_ID="${S3_ACCESS_KEY}" \
  AWS_SECRET_ACCESS_KEY="${S3_SECRET_KEY}" \
  aws s3 cp \
    "${BACKUP_DIR}/${BACKUP_NAME}_full.tar.gz" \
    "s3://${S3_BUCKET}/backups/${BACKUP_NAME}_full.tar.gz" \
    --region "${S3_REGION:-eu-central-1}"
  echo "[$(date)] S3 upload: OK"
fi

# ── 5. Remove old backups (keep N days) ───────────────────────────────────
find "${BACKUP_DIR}" -name "blueprintpharm_*.tar.gz" -mtime +${KEEP_DAYS} -delete
echo "[$(date)] Cleaned backups older than ${KEEP_DAYS} days"

echo "[$(date)] ✅ Backup complete: ${BACKUP_NAME}_full.tar.gz"
