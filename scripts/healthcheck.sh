#!/bin/bash
# ── healthcheck.sh ─────────────────────────────────────────────────────────
# Run this to verify the entire stack is working correctly.
# Usage: bash scripts/healthcheck.sh
# ──────────────────────────────────────────────────────────────────────────
set -euo pipefail

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; NC='\033[0m'
PASS=0; FAIL=0

check() {
  local name="$1"; shift
  if "$@" &>/dev/null; then
    echo -e "${GREEN}  ✔ ${name}${NC}"; ((PASS++))
  else
    echo -e "${RED}  ✗ ${name}${NC}"; ((FAIL++))
  fi
}

warn() { echo -e "${YELLOW}  ⚠ $1${NC}"; }

echo -e "\n  BlueprintPharm — Health Check\n  ══════════════════════════════"

# ── Containers ────────────────────────────────────────────────────────────
echo -e "\n  [Containers]"
check "pharm_db running"        docker inspect -f '{{.State.Running}}' pharm_db | grep -q true
check "pharm_redis running"     docker inspect -f '{{.State.Running}}' pharm_redis | grep -q true
check "pharm_wordpress running" docker inspect -f '{{.State.Running}}' pharm_wordpress | grep -q true
check "pharm_nginx running"     docker inspect -f '{{.State.Running}}' pharm_nginx | grep -q true

# ── Database ──────────────────────────────────────────────────────────────
echo -e "\n  [Database]"
check "MariaDB ping"    docker exec pharm_db mysqladmin ping -h localhost --silent
check "Database exists" docker exec pharm_db mysql -u root -p"${MYSQL_ROOT_PASSWORD:-}" -e "SHOW DATABASES LIKE '${MYSQL_DATABASE:-pharm_wp}';" | grep -q "${MYSQL_DATABASE:-pharm_wp}"

# ── Redis ─────────────────────────────────────────────────────────────────
echo -e "\n  [Redis]"
check "Redis PING" docker exec pharm_redis redis-cli ping | grep -q PONG

# ── Web ───────────────────────────────────────────────────────────────────
echo -e "\n  [Web]"
check "Nginx responds (port 8082)" curl -sf --max-time 10 http://localhost:8082 -o /dev/null
check "WordPress homepage loads"   curl -sf --max-time 10 http://localhost:8082 | grep -qi "wordpress\|woocommerce\|fitsupplements\|pharm"
check "WP Admin accessible"        curl -sf --max-time 10 http://localhost:8082/wp-login.php -o /dev/null
check "Security header present"    curl -sI http://localhost:8082 | grep -qi "x-content-type-options"

# ── WordPress internals ───────────────────────────────────────────────────
echo -e "\n  [WordPress]"
check "WP is installed"     docker exec pharm_wordpress wp core is-installed --allow-root
check "WooCommerce active"  docker exec pharm_wordpress wp plugin is-active woocommerce --allow-root
check "Redis Cache active"  docker exec pharm_wordpress wp plugin is-active redis-cache --allow-root
check "No update required"  docker exec pharm_wordpress wp core check-update --allow-root 2>&1 | grep -q "WordPress is at the latest version"

# ── PHP ───────────────────────────────────────────────────────────────────
echo -e "\n  [PHP Config]"
check "memory_limit >= 256M" docker exec pharm_wordpress php -r 'echo ini_get("memory_limit");' | grep -qE '(256|512|1024)M'
check "upload_max_filesize >= 32M" docker exec pharm_wordpress php -r 'echo ini_get("upload_max_filesize");' | grep -qE '(3[2-9]|[4-9][0-9]|1[0-9]{2})M\|(128)M'
check "OPcache enabled"      docker exec pharm_wordpress php -r 'echo ini_get("opcache.enable");' | grep -q 1

# ── Summary ───────────────────────────────────────────────────────────────
echo ""
echo -e "  ══════════════════════════════"
echo -e "  Results: ${GREEN}${PASS} passed${NC}  ${RED}${FAIL} failed${NC}"
echo -e "  ══════════════════════════════"

if [ "$FAIL" -gt 0 ]; then
  echo -e "\n  ${RED}Some checks failed. Review the output above.${NC}"
  echo -e "  Run: docker-compose logs -f to debug\n"
  exit 1
else
  echo -e "\n  ${GREEN}All systems operational! 🚀${NC}\n"
fi
