#!/bin/bash
# ── perf-check.sh ─────────────────────────────────────────────────────────
# Quick Core Web Vitals / performance audit using curl + docker stats.
# Run after site is live: bash perf-check.sh
# ─────────────────────────────────────────────────────────────────────────
set -e

SITE="http://localhost:8080"
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

echo -e "${GREEN}▶ Container resource usage:${NC}"
docker stats --no-stream \
  pharm_wordpress pharm_db pharm_redis pharm_nginx \
  --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"

echo ""
echo -e "${GREEN}▶ Response time check (3 requests):${NC}"
for i in 1 2 3; do
  TIME=$(curl -o /dev/null -s -w "%{time_total}s\n" "$SITE/")
  echo "  Request $i: ${TIME}"
done

echo ""
echo -e "${GREEN}▶ Cache header check:${NC}"
curl -sI "$SITE/" | grep -E "X-Cache|Cache-Control|X-Redis|Pragma" || \
  echo -e "${YELLOW}  No cache headers detected yet — activate caching plugin first.${NC}"

echo ""
echo -e "${GREEN}▶ GZIP check:${NC}"
curl -sI --compressed "$SITE/" | grep -i "content-encoding" || \
  echo -e "${YELLOW}  No gzip detected — check nginx config.${NC}"

echo ""
echo -e "${GREEN}▶ Redis ping:${NC}"
docker exec pharm_redis redis-cli ping

echo ""
echo -e "${GREEN}▶ WooCommerce status:${NC}"
docker exec pharm_wordpress wp --allow-root wc system_status list 2>/dev/null | head -30 || \
  echo -e "${YELLOW}  WP-CLI not ready yet.${NC}"
