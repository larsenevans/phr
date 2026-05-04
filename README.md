# 🏋️ BlueprintPharm — Fitness Supplements E-Shop

WordPress + WooCommerce e-commerce stack for fitness supplements. Multi-language (SK/CZ/EN/DE/HU), Redis-cached, SEO-ready.

---

## 📁 Project Structure

```
blueprintpharm/
├── docker-compose.yml       ← Full stack definition
├── Dockerfile               ← Custom WordPress PHP 8.2-FPM image
├── .env                     ← Secrets & credentials (DO NOT commit)
├── nginx/
│   └── default.conf         ← Optimized Nginx config
├── php/
│   └── custom.ini           ← PHP memory/upload limits
├── setup.sh                 ← One-command auto-installer (Linux/macOS/WSL)
└── wp-content/              ← Created on first run (themes, plugins, uploads)
```

---

## 🚀 Quick Start

### Option A — Automated (Linux / macOS / WSL)
```bash
chmod +x setup.sh
./setup.sh
```

### Option B — Manual (Windows PowerShell)
```powershell
# 1. Start all containers
docker-compose up -d --build

# 2. Wait ~30 seconds for DB to initialize, then:
#    Open browser → http://localhost:8080
#    Complete the WordPress installation wizard manually.
```

---

## 🌐 Services & URLs

| Service    | URL                          | Notes                     |
|------------|------------------------------|---------------------------|
| WordPress  | http://localhost:8080        | Main site                 |
| WP Admin   | http://localhost:8080/wp-admin | user: admin / Admin2026! |
| phpMyAdmin | http://localhost:8081        | DB GUI                    |

---

## 🔌 Plugins (auto-installed via setup.sh)

| Plugin              | Purpose                            |
|---------------------|------------------------------------|
| WooCommerce         | E-commerce core                    |
| Polylang            | 5 languages (SK/CZ/EN/DE/HU)       |
| RankMath SEO        | SEO + Schema markup                |
| Astra Sites         | Starter templates                  |
| Redis Cache         | Object caching via Redis           |
| WP-Optimize         | Page cache + asset minification    |
| Advanced Custom Fields | Nutritional value tables        |

---

## 🌍 Adding Languages (Polylang)

After installation, go to **Settings → Languages** and add:
- 🇸🇰 Slovenčina *(primary)*
- 🇨🇿 Čeština
- 🇬🇧 English
- 🇩🇪 Deutsch
- 🇭🇺 Magyar

---

## ⚡ Performance Notes

- **Redis** is configured as object cache (`wp redis enable`)
- **OPcache** is tuned inside the Dockerfile
- **Nginx** serves static files with 365-day cache headers
- **WebP** support is compiled into PHP GD

---

## 🛑 Useful Commands

```bash
# Stop everything
docker-compose down

# Stop and wipe all data (full reset!)
docker-compose down -v

# View logs
docker-compose logs -f wordpress

# WP-CLI shortcut
docker exec pharm_wordpress wp <command> --allow-root

# Rebuild after Dockerfile changes
docker-compose up -d --build
```

---

## 🔒 Security Checklist (before going live)

- [ ] Change all passwords in `.env`
- [ ] Generate fresh WP salts: https://api.wordpress.org/secret-key/1.1/salt/
- [ ] Disable phpMyAdmin port 8081 (remove from docker-compose.yml)
- [ ] Add SSL certificate (Let's Encrypt / Cloudflare)
- [ ] Set `WORDPRESS_DEBUG=false` in docker-compose.yml
