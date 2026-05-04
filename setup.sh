#!/bin/bash
set -e

# ── Colors ─────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

echo -e "${GREEN}
╔══════════════════════════════════════════════════╗
║   BlueprintPharm — Docker Setup Script           ║
║   WordPress + WooCommerce + Redis + MariaDB      ║
╚══════════════════════════════════════════════════╝
${NC}"

# ── 1. Check requirements ──────────────────────────────────────────────────
for cmd in docker docker-compose curl; do
  if ! command -v "$cmd" &>/dev/null; then
    echo -e "${RED}✗ '$cmd' not found. Please install it first.${NC}"
    exit 1
  fi
done
echo -e "${GREEN}✔ Docker & docker-compose found${NC}"

# ── 2. Create .env if missing ──────────────────────────────────────────────
if [ ! -f .env ]; then
  echo -e "${YELLOW}⚠ .env file not found — copying from .env.example${NC}"
  cp .env.example .env
fi

# ── 3. Create local wp-content dir ────────────────────────────────────────
mkdir -p wp-content/{themes,plugins,uploads}
echo -e "${GREEN}✔ wp-content directories ready${NC}"

# ── 4. Build & start containers ───────────────────────────────────────────
echo -e "${YELLOW}▶ Building Docker images (this may take a few minutes)...${NC}"
docker-compose up -d --build

# ── 5. Wait for DB to be healthy ──────────────────────────────────────────
echo -e "${YELLOW}⏳ Waiting for MariaDB to be ready...${NC}"
until docker exec pharm_db mysqladmin ping -h "localhost" --silent 2>/dev/null; do
  printf '.'
  sleep 2
done
echo -e "\n${GREEN}✔ MariaDB is ready${NC}"

# ── 6. Wait for WordPress container ──────────────────────────────────────
sleep 5

# ── 7. Install WordPress core via WP-CLI ──────────────────────────────────
echo -e "${YELLOW}▶ Installing WordPress core...${NC}"
docker exec pharm_wordpress wp core install \
  --allow-root \
  --url="http://localhost:8080" \
  --title="FitSupplements SK" \
  --admin_user="admin" \
  --admin_password="Admin2026!" \
  --admin_email="admin@fitsupplements.sk" \
  --skip-email \
  --locale=sk_SK

# ── 8. Install & activate plugins ─────────────────────────────────────────
echo -e "${YELLOW}▶ Installing plugins...${NC}"

PLUGINS=(
  "woocommerce"
  "polylang"
  "seo-by-rank-math"
  "astra-sites"
  "redis-cache"
  "wp-optimize"
  "advanced-custom-fields"
)

for plugin in "${PLUGINS[@]}"; do
  echo -e "  Installing ${plugin}..."
  docker exec pharm_wordpress wp plugin install "$plugin" --activate --allow-root || \
    echo -e "${YELLOW}  ⚠ Could not install ${plugin} — install manually${NC}"
done

# ── 9. Install Astra theme ────────────────────────────────────────────────
echo -e "${YELLOW}▶ Installing Astra theme...${NC}"
docker exec pharm_wordpress wp theme install astra --activate --allow-root

# ── 10. Set SEO-friendly permalinks ──────────────────────────────────────
echo -e "${YELLOW}▶ Setting permalink structure...${NC}"
docker exec pharm_wordpress wp rewrite structure '/%category%/%postname%/' --allow-root
docker exec pharm_wordpress wp rewrite flush --allow-root

# ── 11. Configure WooCommerce basics ─────────────────────────────────────
echo -e "${YELLOW}▶ Configuring WooCommerce...${NC}"
docker exec pharm_wordpress wp option update woocommerce_currency "EUR" --allow-root
docker exec pharm_wordpress wp option update woocommerce_currency_pos "right_space" --allow-root
docker exec pharm_wordpress wp option update woocommerce_weight_unit "kg" --allow-root
docker exec pharm_wordpress wp option update woocommerce_dimension_unit "cm" --allow-root

# ── 12. Enable Redis object cache ─────────────────────────────────────────
echo -e "${YELLOW}▶ Enabling Redis object cache...${NC}"
docker exec pharm_wordpress wp redis enable --allow-root || true

# ── Done ──────────────────────────────────────────────────────────────────
echo -e "${GREEN}
╔══════════════════════════════════════════════════╗
║   ✅  Setup Complete!                            ║
╠══════════════════════════════════════════════════╣
║  🌐  WordPress:   http://localhost:8080          ║
║  🔧  WP Admin:    http://localhost:8080/wp-admin ║
║  🗄️  phpMyAdmin:  http://localhost:8081          ║
║  👤  Admin user:  admin                          ║
║  🔑  Admin pass:  Admin2026!                     ║
╚══════════════════════════════════════════════════╝
${NC}"
