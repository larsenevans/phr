#!/bin/bash
# ── deploy.sh ─────────────────────────────────────────────────────────────
# Automated deployment script for production VPS.
# Run this script to update the live environment with the latest code.
# ─────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🚀 Starting BlueprintPharm Deployment..."

# 1. Backup the database before applying changes
echo "💾 Backing up current database..."
bash "${SCRIPT_DIR}/backup.sh" || echo "⚠️ Backup script failed or is not executable, proceeding with caution."

# 2. Pull the latest code from the main branch
echo "📥 Pulling latest code from GitHub..."
cd "${PROJECT_DIR}"
git fetch origin main
git reset --hard origin/main

# 3. Rebuild and restart containers
echo "🐳 Rebuilding and starting Docker containers..."
docker compose -f docker-compose.yml -f docker-compose.prod.yml up --build -d

# 4. Flush the Redis object cache to ensure new code loads properly
echo "🧹 Flushing Redis Object Cache..."
docker exec pharm_wordpress wp redis flush --allow-root || echo "⚠️ Redis flush failed (maybe Redis is not enabled yet)."

# 5. Check health
echo "🩺 Running health check..."
bash "${SCRIPT_DIR}/healthcheck.sh"

echo "✅ Deployment completed successfully!"
