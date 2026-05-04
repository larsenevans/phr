# BlueprintPharm — Architecture

> WordPress + WooCommerce Fitness Supplements E-Shop  
> Multi-language (SK/CZ/EN/DE/HU) · Redis-cached · Docker-based

---

## System Architecture Diagram

```text
┌─────────────────────────────────────────────────────────────────────┐
│                        INTERNET / CLIENT                            │
└─────────────────────────┬───────────────────────────────────────────┘
                          │ HTTPS (443) / HTTP (80)
┌─────────────────────────▼───────────────────────────────────────────┐
│                    Cloudflare (CDN + WAF)                           │
│              DDoS protection · Global CDN · SSL offload             │
└─────────────────────────┬───────────────────────────────────────────┘
                          │
┌─────────────────────────▼───────────────────────────────────────────┐
│                         VPS / Cloud Server                          │
│                        Ubuntu 22.04 LTS                             │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │                    Docker Network: pharm_net                  │  │
│  │                                                               │  │
│  │  ┌─────────────────────┐    ┌──────────────────────────────┐  │  │
│  │  │   nginx:alpine      │    │  wordpress:php8.2-fpm        │  │  │
│  │  │   pharm_nginx       │    │  pharm_wordpress             │  │  │
│  │  │                     │    │                              │  │  │
│  │  │  :80 → HTTP         │    │  Custom Dockerfile:          │  │  │
│  │  │  :443 → HTTPS       │◄──►│  • GD + WebP support        │  │  │
│  │  │                     │    │  • OPcache tuned             │  │  │
│  │  │  Serves static      │    │  • WP-CLI installed          │  │  │
│  │  │  assets with 365d   │    │  • Redis PHP extension       │  │  │
│  │  │  cache headers      │    │                              │  │  │
│  │  │                     │    │  Plugins:                    │  │  │
│  │  │  FastCGI proxy      │    │  • WooCommerce               │  │  │
│  │  │  → wordpress:9000   │    │  • Polylang (5 languages)    │  │  │
│  │  └─────────────────────┘    │  • RankMath SEO              │  │  │
│  │           │                 │  • Redis Cache               │  │  │
│  │           │                 │  • WP-Optimize               │  │  │
│  │           │                 │  • ACF (nutritional tables)  │  │  │
│  │           │                 │  • Wordfence (security)      │  │  │
│  │           │                 └──────────────┬───────────────┘  │  │
│  │           │                                │                  │  │
│  │           │                 ┌──────────────▼───────────────┐  │  │
│  │           │                 │   redis:alpine               │  │  │
│  │           │                 │   pharm_redis                │  │  │
│  │           │                 │                              │  │  │
│  │           │                 │   Object Cache               │  │  │
│  │           │                 │   maxmemory: 256MB           │  │  │
│  │           │                 │   policy: allkeys-lru        │  │  │
│  │           │                 └──────────────────────────────┘  │  │
│  │           │                                                   │  │
│  │           │                 ┌──────────────────────────────┐  │  │
│  │           │                 │   mariadb:latest             │  │  │
│  │           └────────────────►│   pharm_db                   │  │  │
│  │                             │                              │  │  │
│  │                             │   Database: pharm_wp         │  │  │
│  │                             │   Prefix: pharm_             │  │  │
│  │                             │   Health checks: enabled     │  │  │
│  │                             └──────────────────────────────┘  │  │
│  │                                                               │  │
│  │  ┌──────────────────────────────────────────────────────────┐ │  │
│  │  │  Docker Volumes (persistent data)                        │ │  │
│  │  │  • db_data    → /var/lib/mysql                           │ │  │
│  │  │  • redis_data → /data                                    │ │  │
│  │  │  • wp_data    → /var/www/html (WordPress core files)     │ │  │
│  │  │  • ./wp-content → bind-mount (dev: rw, prod: ro)        │ │  │
│  │  └──────────────────────────────────────────────────────────┘ │  │
│  └───────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Request Flow

```text
Browser Request
    │
    ▼
Cloudflare CDN ──► Static asset? ──► Return cached (edge)
    │
    │ Dynamic request
    ▼
Nginx (TLS termination, security headers, gzip)
    │
    ├──► Static files (CSS/JS/images) ──► Serve directly (365d cache)
    │
    └──► PHP request ──► FastCGI ──► WordPress PHP-FPM
                                         │
                                         ├──► Redis Object Cache ──► HIT → return
                                         │                         └──► MISS ↓
                                         └──► MariaDB → build response → store in Redis
```

---

## WordPress Plugin Architecture

| Plugin | Purpose | Key Config |
| :--- | :--- | :--- |
| **WooCommerce** | E-commerce engine | EUR, kg, incl. tax |
| **Polylang** | Multi-language (5 langs) | SK primary, CZ/EN/DE/HU secondary |
| **RankMath SEO** | On-page SEO + Schema | Product schema, sitemap |
| **Redis Cache** | Object cache driver | Connects to pharm_redis |
| **WP-Optimize** | Page cache + minify | JS/CSS minification, WebP |
| **ACF** | Custom fields (nutrition) | nutritional tables per product |
| **Wordfence** | Security WAF | Login lockout, malware scan |
| **Contact Form 7** | Inquiry forms | B2B wholesale form |

---

## Database Schema (Key WooCommerce Tables)

```text
pharm_posts          → Products, pages, orders
pharm_postmeta       → Product attributes, prices, SKUs, ACF fields
pharm_terms          → Categories (Proteíny, Vitamíny, etc.)
pharm_term_taxonomy  → WooCommerce taxonomy
pharm_options        → WooCommerce settings, Polylang config
pharm_wc_orders      → HPOS (High-Performance Order Storage)
```

---

## Multi-Language Structure (Polylang)

```text
yourdomain.sk/          ← SK (primary, default)
yourdomain.sk/cs/       ← CZ
yourdomain.sk/en/       ← EN
yourdomain.sk/de/       ← DE
yourdomain.sk/hu/       ← HU

Sitemaps:
yourdomain.sk/sitemap.xml      ← All languages
yourdomain.sk/sk-sitemap.xml
yourdomain.sk/cs-sitemap.xml
... etc.
```

---

## CI/CD Pipeline

```text
Developer push
    │
    ▼
GitHub Actions CI
    ├── Lint (PHP, Nginx config)
    ├── Security scan (TruffleHog, Trivy)
    ├── Build Docker image
    ├── Push to GHCR
    └── Smoke test (curl WordPress, check headers)
            │
            ▼ (on merge to main)
GitHub Actions CD → Staging
    ├── SSH to staging server
    ├── git pull + docker compose up
    └── wp core update-db + cache flush
            │
            ▼ (on git tag v*.*.*)
GitHub Actions CD → Production
    ├── DB backup (mysqldump)
    ├── SSH to production server
    ├── git pull + docker compose up
    ├── wp core update-db + cache flush
    └── Slack notification
```
