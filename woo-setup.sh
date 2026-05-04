#!/bin/bash
# ── woo-setup.sh ──────────────────────────────────────────────────────────
# Run AFTER setup.sh — creates WooCommerce product attributes, sample
# product, WP pages and activates the child theme.
# Usage: bash woo-setup.sh
# ─────────────────────────────────────────────────────────────────────────
set -e

WP="docker exec pharm_wordpress wp --allow-root"

echo "▶ Activating FitSupplements child theme..."
$WP theme activate fitsupplements-child

echo "▶ Creating WooCommerce product attributes..."

# Príchuť (Flavour)
$WP wc product_attribute create \
  --name="Príchuť" \
  --slug="prichut" \
  --type="select" \
  --has_archives=1 \
  --user=1

# Hmotnosť balenia (Package weight)
$WP wc product_attribute create \
  --name="Hmotnosť" \
  --slug="hmotnost" \
  --type="select" \
  --has_archives=1 \
  --user=1

# Typ proteínu (Protein type)
$WP wc product_attribute create \
  --name="Typ proteínu" \
  --slug="typ-proteinu" \
  --type="select" \
  --has_archives=1 \
  --user=1

# Cieľ (Goal)
$WP wc product_attribute create \
  --name="Cieľ" \
  --slug="ciel" \
  --type="select" \
  --has_archives=1 \
  --user=1

echo "▶ Creating product categories..."
$WP wc product_cat create --name="Proteíny"          --slug="proteiny"            --user=1
$WP wc product_cat create --name="Aminokyseliny"     --slug="aminokyseliny"       --user=1
$WP wc product_cat create --name="Vitamíny"          --slug="vitaminy"            --user=1
$WP wc product_cat create --name="Predtréningové"    --slug="predtreningove"      --user=1
$WP wc product_cat create --name="Kreatín"           --slug="kreatin"             --user=1
$WP wc product_cat create --name="Chudnutie"         --slug="chudnutie"           --user=1

echo "▶ Creating sample product (Whey Protein – Čokoláda 1 kg)..."
$WP wc product create \
  --name="Whey Protein 100% – Čokoláda 1 kg" \
  --type=simple \
  --regular_price="34.90" \
  --status=publish \
  --catalog_visibility=visible \
  --short_description="Prémiový srvátkový proteín s 24 g bielkovín na porciu. Bez pridaného cukru. Vyrobené v EÚ." \
  --user=1

echo "▶ Setting up WooCommerce pages..."
$WP wc --user=1 tool run install_pages

echo "▶ Configuring Polylang languages..."
$WP option set polylang '{"browser":0,"rewrite":1}' --format=json || true

echo "▶ Setting WooCommerce tax options..."
$WP option update woocommerce_calc_taxes          "yes"
$WP option update woocommerce_prices_include_tax  "yes"
$WP option update woocommerce_tax_display_shop    "incl"
$WP option update woocommerce_tax_display_cart    "incl"

echo "▶ Enabling WooCommerce HPOS (High-Performance Order Storage)..."
$WP option update woocommerce_feature_hpos_enabled "yes" || true

echo "▶ Flushing rewrite rules..."
$WP rewrite flush

echo ""
echo "✅  WooCommerce setup complete!"
echo "   → Admin: http://localhost:8080/wp-admin"
echo "   → Shop:  http://localhost:8080/shop"
