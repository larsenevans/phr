# ════════════════════════════════════════════════════════════════════════════
#  BlueprintPharm — Windows PowerShell Setup Script
#  Run from project root: .\scripts\setup-windows.ps1
#  Requirements: Docker Desktop, PowerShell 5+
# ════════════════════════════════════════════════════════════════════════════

param(
    [switch]$SkipBuild,
    [switch]$Reset,
    [switch]$WooSetup
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path $PSScriptRoot -Parent

function Write-Header {
    param([string]$Text)
    Write-Host ""
    Write-Host "  $Text" -ForegroundColor Cyan
    Write-Host ("  " + "─" * ($Text.Length)) -ForegroundColor DarkCyan
}

function Write-OK   { param([string]$T) Write-Host "  ✔ $T" -ForegroundColor Green }
function Write-Warn { param([string]$T) Write-Host "  ⚠ $T" -ForegroundColor Yellow }
function Write-Fail { param([string]$T) Write-Host "  ✗ $T" -ForegroundColor Red }

function Test-Command { param([string]$cmd) return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

# ── Banner ─────────────────────────────────────────────────────────────────
Clear-Host
Write-Host @"

  ██████╗ ██╗     ██╗   ██╗███████╗██████╗ ██████╗ ██╗███╗   ██╗████████╗
  ██╔══██╗██║     ██║   ██║██╔════╝██╔══██╗██╔══██╗██║████╗  ██║╚══██╔══╝
  ██████╔╝██║     ██║   ██║█████╗  ██████╔╝██████╔╝██║██╔██╗ ██║   ██║   
  ██╔══██╗██║     ██║   ██║██╔══╝  ██╔═══╝ ██╔══██╗██║██║╚██╗██║   ██║   
  ██████╔╝███████╗╚██████╔╝███████╗██║     ██║  ██║██║██║ ╚████║   ██║   
  ╚═════╝ ╚══════╝ ╚═════╝ ╚══════╝╚═╝     ╚═╝  ╚═╝╚═╝╚═╝  ╚═══╝   ╚═╝   
                    ██████╗ ██╗  ██╗ █████╗ ██████╗ ███╗   ███╗
                    ██╔══██╗██║  ██║██╔══██╗██╔══██╗████╗ ████║
                    ██████╔╝███████║███████║██████╔╝██╔████╔██║
                    ██╔═══╝ ██╔══██║██╔══██║██╔══██╗██║╚██╔╝██║
                    ██║     ██║  ██║██║  ██║██║  ██║██║ ╚═╝ ██║
                    ╚═╝     ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝     ╚═╝

  Fitness Supplements E-Shop — WordPress + WooCommerce + Redis + MariaDB
  ════════════════════════════════════════════════════════════════════════
"@ -ForegroundColor Cyan

Set-Location $ProjectRoot

# ── 1. Check prerequisites ─────────────────────────────────────────────────
Write-Header "Checking prerequisites"

foreach ($cmd in @("docker", "docker-compose")) {
    if (Test-Command $cmd) {
        Write-OK "$cmd found"
    } else {
        Write-Fail "$cmd not found. Install Docker Desktop from https://docker.com/products/docker-desktop"
        exit 1
    }
}

# Check Docker daemon is running
try {
    docker info 2>&1 | Out-Null
    Write-OK "Docker daemon is running"
} catch {
    Write-Fail "Docker daemon is not running. Start Docker Desktop first."
    exit 1
}

# ── 2. Handle --Reset flag ─────────────────────────────────────────────────
if ($Reset) {
    Write-Header "FULL RESET — Removing all containers and volumes"
    Write-Warn "This will DELETE all data (database, uploads, etc.)!"
    $confirm = Read-Host "  Type 'RESET' to confirm"
    if ($confirm -ne "RESET") {
        Write-Warn "Reset cancelled."
        exit 0
    }
    docker-compose down -v --remove-orphans 2>&1 | Out-Null
    Write-OK "All containers and volumes removed"
}

# ── 3. Create .env if missing ──────────────────────────────────────────────
Write-Header "Environment configuration"

if (-not (Test-Path ".env")) {
    if (Test-Path ".env.example") {
        Copy-Item ".env.example" ".env"
        Write-Warn ".env created from .env.example — EDIT IT before running in production!"
    } else {
        Write-Fail ".env.example not found. Cannot create .env"
        exit 1
    }
} else {
    Write-OK ".env file exists"
}

# ── 4. Create required directories ────────────────────────────────────────
Write-Header "Creating directory structure"

$dirs = @(
    "wp-content\themes",
    "wp-content\plugins",
    "wp-content\uploads",
    "wp-content\mu-plugins",
    "logs\nginx",
    "logs\php",
    "ssl"
)

foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Write-OK "Created: $dir"
}

# ── 5. Build & start containers ────────────────────────────────────────────
Write-Header "Starting Docker containers"

if ($SkipBuild) {
    Write-Warn "Skipping Docker build (--SkipBuild flag set)"
    docker-compose up -d
} else {
    Write-Host "  Building Docker images (first run may take 3-5 minutes)..." -ForegroundColor Yellow
    docker-compose up -d --build
}

if ($LASTEXITCODE -ne 0) {
    Write-Fail "Docker compose failed. Check the output above."
    exit 1
}

Write-OK "All containers started"

# ── 6. Wait for MariaDB ────────────────────────────────────────────────────
Write-Header "Waiting for MariaDB to be ready"

$maxAttempts = 30
$attempt = 0
do {
    $attempt++
    Start-Sleep -Seconds 2
    $result = docker exec pharm_db mysqladmin ping -h localhost --silent 2>&1
    if ($result -match "mysqld is alive") {
        Write-OK "MariaDB is ready (attempt $attempt)"
        break
    }
    Write-Host "  Attempt $attempt/$maxAttempts..." -ForegroundColor DarkGray
} while ($attempt -lt $maxAttempts)

if ($attempt -ge $maxAttempts) {
    Write-Fail "MariaDB did not become ready in time. Check: docker logs pharm_db"
    exit 1
}

# Wait extra 5s for WordPress to complete first-run setup
Start-Sleep -Seconds 8

# ── 7. Auto WP Install via WP-CLI ─────────────────────────────────────────
Write-Header "Installing WordPress core"

# Load .env values
$envContent = Get-Content ".env" | Where-Object { $_ -match "^[A-Z_]+=." }
$envVars = @{}
foreach ($line in $envContent) {
    $parts = $line -split "=", 2
    if ($parts.Count -eq 2) { $envVars[$parts[0]] = $parts[1] }
}

$wpUrl      = if ($envVars["WP_SITE_URL"])      { $envVars["WP_SITE_URL"] }      else { "http://localhost:8082" }
$adminUser  = if ($envVars["WP_ADMIN_USER"])     { $envVars["WP_ADMIN_USER"] }    else { "admin" }
$adminPass  = if ($envVars["WP_ADMIN_PASSWORD"]) { $envVars["WP_ADMIN_PASSWORD"] } else { "Admin2026!" }
$adminEmail = if ($envVars["WP_ADMIN_EMAIL"])    { $envVars["WP_ADMIN_EMAIL"] }   else { "admin@blueprintpharm.sk" }

# Check if WP is already installed
$wpInstalled = docker exec pharm_wordpress wp core is-installed --allow-root 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-OK "WordPress already installed — skipping core install"
} else {
    docker exec pharm_wordpress wp core install `
        --allow-root `
        --url="$wpUrl" `
        --title="BlueprintPharm" `
        --admin_user="$adminUser" `
        --admin_password="$adminPass" `
        --admin_email="$adminEmail" `
        --skip-email `
        --locale=sk_SK

    if ($LASTEXITCODE -eq 0) {
        Write-OK "WordPress installed successfully"
    } else {
        Write-Warn "WP core install may have failed — check manually at $wpUrl/wp-admin"
    }
}

# ── 8. Install plugins ─────────────────────────────────────────────────────
Write-Header "Installing plugins"

$plugins = @(
    "woocommerce",
    "polylang",
    "seo-by-rank-math",
    "redis-cache",
    "wp-optimize",
    "advanced-custom-fields",
    "contact-form-7",
    "wordfence"
)

foreach ($plugin in $plugins) {
    Write-Host "  Installing $plugin..." -ForegroundColor Gray
    docker exec pharm_wordpress wp plugin install $plugin --activate --allow-root 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-OK $plugin } else { Write-Warn "$plugin failed — install manually in WP Admin" }
}

# ── 9. Install Astra theme ─────────────────────────────────────────────────
Write-Header "Installing Astra theme"
docker exec pharm_wordpress wp theme install astra --activate --allow-root 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) { Write-OK "Astra theme activated" } else { Write-Warn "Astra install failed" }

# ── 10. WooCommerce base config ────────────────────────────────────────────
Write-Header "Configuring WooCommerce"

$wooOptions = @{
    "woocommerce_currency"          = "EUR"
    "woocommerce_currency_pos"      = "right_space"
    "woocommerce_weight_unit"       = "kg"
    "woocommerce_dimension_unit"    = "cm"
    "woocommerce_calc_taxes"        = "yes"
    "woocommerce_prices_include_tax" = "yes"
    "woocommerce_tax_display_shop"  = "incl"
    "woocommerce_tax_display_cart"  = "incl"
}

foreach ($opt in $wooOptions.GetEnumerator()) {
    docker exec pharm_wordpress wp option update $opt.Key $opt.Value --allow-root 2>&1 | Out-Null
}
Write-OK "WooCommerce configured (EUR, kg, taxes included)"

# ── 11. Permalinks ────────────────────────────────────────────────────────
docker exec pharm_wordpress wp rewrite structure '/%category%/%postname%/' --allow-root 2>&1 | Out-Null
docker exec pharm_wordpress wp rewrite flush --allow-root 2>&1 | Out-Null
Write-OK "SEO-friendly permalink structure set"

# ── 12. Enable Redis cache ────────────────────────────────────────────────
Write-Header "Enabling Redis object cache"
docker exec pharm_wordpress wp redis enable --allow-root 2>&1 | Out-Null
Write-OK "Redis cache enabled"

# ── 13. WooCommerce extended setup (if --WooSetup flag) ───────────────────
if ($WooSetup) {
    Write-Header "Running extended WooCommerce setup"
    docker exec pharm_wordpress bash /tmp/woo-setup.sh --allow-root 2>&1
    Write-OK "Extended WooCommerce setup complete"
}

# ── Done! ─────────────────────────────────────────────────────────────────
Write-Host @"

  ════════════════════════════════════════════════════════
   ✅  BlueprintPharm is ready!
  ════════════════════════════════════════════════════════
   🌐  WordPress:    $wpUrl
   🔧  WP Admin:     $wpUrl/wp-admin
   🗄️  phpMyAdmin:   http://localhost:8081
   👤  Admin user:   $adminUser
   🔑  Admin pass:   $adminPass
  ════════════════════════════════════════════════════════
   Next steps:
   1. Open WP Admin → Settings → Languages (Polylang)
   2. Add SK, CZ, EN, DE, HU languages
   3. Go to Appearance → Astra → Starter Templates
   4. Import a Fitness/Health starter template
   5. Run: .\scripts\setup-windows.ps1 -WooSetup
  ════════════════════════════════════════════════════════
"@ -ForegroundColor Green
