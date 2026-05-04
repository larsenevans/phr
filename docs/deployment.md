# BlueprintPharm — Deployment Guide

> WordPress + WooCommerce + Redis + MariaDB · Docker Stack

---

## Table of Contents

1. [Local Development (Windows)](#1-local-development-windows)
2. [First-Time Setup](#2-first-time-setup)
3. [Production Deployment (VPS/Cloud)](#3-production-deployment-vpscloud)
4. [SSL / HTTPS Setup](#4-ssl--https-setup)
5. [CI/CD via GitHub Actions](#5-cicd-via-github-actions)
6. [Backup & Restore](#6-backup--restore)
7. [Troubleshooting](#7-troubleshooting)
8. [Pre-Launch Security Checklist](#8-pre-launch-security-checklist)

---

## 1. Local Development (Windows)

### Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop) (v4+)
- PowerShell 5+ (built into Windows 10/11)
- Git

### Quick Start (One Command)

```powershell
# In project root:
.\scripts\setup-windows.ps1
```

This script will:

- ✅ Check Docker is running
- ✅ Create `.env` from `.env.example` if missing
- ✅ Build the custom WordPress image
- ✅ Start all 4 containers (DB, Redis, WordPress, Nginx)
- ✅ Install WordPress + WooCommerce via WP-CLI
- ✅ Install all plugins automatically
- ✅ Configure EUR currency, kg units, tax settings

### Manual Start (if script fails)

```powershell
# Start containers
docker compose up -d --build

# Wait 30-60 seconds, then open:
Start-Process "http://localhost:8082"
```

### Dev URLs

| Service | URL |
| :--- | :--- |
| WordPress | <http://localhost:8082> |
| WP Admin | <http://localhost:8082/wp-admin> |
| phpMyAdmin | <http://localhost:8081> |

---

## 2. First-Time Setup

### 2a. Configure Languages (Polylang)

1. WP Admin → **Languages** → **Add a new language**
2. Add in order:
    - 🇸🇰 `sk_SK` — Slovenčina *(set as default)*
    - 🇨🇿 `cs_CZ` — Čeština
    - 🇬🇧 `en_US` — English
    - 🇩🇪 `de_DE` — Deutsch
    - 🇭🇺 `hu_HU` — Magyar

### 2b. Install Starter Template (Astra)

1. **Appearance → Starter Templates**
2. Search: **"Fitness"** or **"Gym"**
3. Import full site or single page

### 2c. Configure WooCommerce Wizard

- **Store → Settings → General**: Set store address (Slovakia)
- **Products → Tax**: Enable taxes, rates for SK/EU
- **Payments**: Enable PayPal, Stripe, or bank transfer
- **Shipping**: Add zones (SK, CZ, EU)

### 2d. Generate WordPress Security Salts

```bash
# Generate fresh salts
curl https://api.wordpress.org/secret-key/1.1/salt/
```

Copy the output into your `.env` file.

---

## 3. Production Deployment (VPS/Cloud)

### Recommended Specs

| Component | Minimum | Recommended |
| :--- | :--- | :--- |
| vCPU | 2 | 4 |
| RAM | 2 GB | 4–8 GB |
| Disk | 20 GB SSD | 80 GB SSD |
| OS | Ubuntu 22.04 LTS | Ubuntu 22.04 LTS |

### Providers

- **Hetzner** (cheapest EU, excellent performance): CX21 ~5€/month
- **DigitalOcean**: Droplet 2 vCPU / 4 GB RAM ~24$/month
- **AWS EC2**: t3.medium + RDS (more complex, enterprise)

### Server Setup (Ubuntu 22.04)

```bash
# 1. Update system
sudo apt update && sudo apt upgrade -y

# 2. Install Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker

# 3. Install Docker Compose
sudo apt install docker-compose-plugin -y

# 4. Install Git
sudo apt install git -y

# 5. Create project directory
sudo mkdir -p /opt/blueprintpharm
sudo chown $USER:$USER /opt/blueprintpharm

# 6. Clone your repo
git clone https://github.com/YOUR_ORG/blueprintpharm.git /opt/blueprintpharm
cd /opt/blueprintpharm

# 7. Configure .env (PRODUCTION VALUES!)
cp .env.example .env
nano .env  # Edit all values!
```

### Deploy with Production Overrides

```bash
# Start production stack (no phpMyAdmin, resource limits, log rotation)
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build

# Verify all services are healthy
bash scripts/healthcheck.sh
```

---

## 4. SSL / HTTPS Setup

### Option A — Certbot (Let's Encrypt, Free)

```bash
# Install Certbot
sudo apt install certbot -y

# Stop Nginx temporarily
docker compose stop nginx

# Get certificate
sudo certbot certonly --standalone \
  -d yourdomain.sk \
  -d www.yourdomain.sk \
  --email admin@yourdomain.sk \
  --agree-tos

# Copy certs to project
sudo mkdir -p nginx/ssl
sudo cp /etc/letsencrypt/live/yourdomain.sk/fullchain.pem nginx/ssl/
sudo cp /etc/letsencrypt/live/yourdomain.sk/privkey.pem nginx/ssl/

# Switch to production Nginx config
cp nginx/prod.conf nginx/default.conf
# Edit domain name in nginx/default.conf!
sed -i 's/${SITE_DOMAIN}/yourdomain.sk/g' nginx/default.conf

# Restart
docker compose up -d nginx

# Auto-renewal cron
echo "0 12 * * * root certbot renew --quiet && docker compose -f /opt/blueprintpharm/docker-compose.yml restart nginx" | sudo tee /etc/cron.d/certbot-renew
```

### Option B — Cloudflare (Simplest)

1. Point DNS to your server IP
2. In Cloudflare: **SSL/TLS → Full (strict)**
3. Keep Nginx running on port 80 only (Cloudflare handles HTTPS)

---

## 5. CI/CD via GitHub Actions

### Required GitHub Secrets

Go to: `Settings → Secrets and Variables → Actions`

| Secret | Value |
| :--- | :--- |
| `MYSQL_ROOT_PASSWORD` | Strong DB root password |
| `MYSQL_PASSWORD` | Strong DB user password |
| `WP_AUTH_KEY` | From WordPress salts generator |
| `WP_SECURE_AUTH_KEY` | From WordPress salts generator |
| `WP_LOGGED_IN_KEY` | From WordPress salts generator |
| `WP_NONCE_KEY` | From WordPress salts generator |
| `STAGING_HOST` | Staging server IP |
| `STAGING_USER` | SSH username (e.g. `deploy`) |
| `STAGING_SSH_KEY` | Private SSH key (PEM format) |
| `PROD_HOST` | Production server IP |
| `PROD_USER` | SSH username |
| `PROD_SSH_KEY` | Private SSH key |
| `SLACK_WEBHOOK_URL` | Optional Slack notifications |

### Workflow

```text
Push to develop → CI (lint + build + smoke test)
Push to main    → CI + CD to staging
Tag v1.0.0      → CI + CD to staging + CD to production
```

---

## 6. Backup & Restore

### Automatic Backup (production sidecar)

Running 24/7 via `docker-compose.prod.yml` — dumps DB daily at 3:00 AM to `./backups/`.

### Manual Backup

```bash
bash scripts/backup.sh
# Backup saved to: ./backups/blueprintpharm_YYYY-MM-DD_HH-MM-SS_full.tar.gz
```

### Restore from Backup

```bash
# 1. Stop WordPress (but keep DB running)
docker compose stop wordpress nginx

# 2. Extract backup
tar -xzf backups/blueprintpharm_2026-01-01_03-00-00_full.tar.gz -C /tmp/restore/

# 3. Restore DB
docker exec -i pharm_db mysql \
  -u root -p"${MYSQL_ROOT_PASSWORD}" \
  pharm_wp < /tmp/restore/blueprintpharm_*.sql

# 4. Restore wp-content
tar -xzf /tmp/restore/blueprintpharm_*_content.tar.gz -C .

# 5. Restart
docker compose up -d
```

---

## 7. Troubleshooting

### WordPress shows "Error establishing database connection"

```bash
# Check DB is healthy
docker exec pharm_db mysqladmin ping -h localhost
# Check logs
docker logs pharm_db --tail=50
# Verify .env credentials match docker-compose.yml
grep MYSQL .env
```

### Redis not working

```bash
docker exec pharm_redis redis-cli ping  # Should return PONG
docker exec pharm_wordpress wp redis status --allow-root
# If not connected:
docker exec pharm_wordpress wp redis enable --allow-root
```

### Nginx 502 Bad Gateway

```bash
# WordPress container not ready yet
docker logs pharm_wordpress --tail=30
# Usually just needs 30-60s to start
```

### Out of disk space

```bash
# Clean Docker
docker system prune -f
# Clean old backups
find ./backups -name "*.tar.gz" -mtime +7 -delete
```

### WP-CLI permission errors

```bash
# Always use --allow-root flag
docker exec pharm_wordpress wp <command> --allow-root
```

---

## 8. Pre-Launch Security Checklist

### Critical (must do before going live)

- [ ] Change ALL passwords in `.env` from defaults
- [ ] Generate fresh WordPress salts: <https://api.wordpress.org/secret-key/1.1/salt/>
- [ ] Set `WORDPRESS_DEBUG=false` in `.env`
- [ ] Remove phpMyAdmin from production (`--profile dev` only)
- [ ] Enable SSL/HTTPS certificate
- [ ] Set real domain in `WP_SITE_URL`

### WordPress Security

- [ ] Install **Wordfence** security plugin and run initial scan
- [ ] Enable 2FA for admin account (Wordfence or Google Authenticator)
- [ ] Change WP admin username from `admin` to something unique
- [ ] Disable user registration (unless needed)
- [ ] Set `DISALLOW_FILE_EDIT` to `true` (already done in mu-plugin)
- [ ] Review user roles (no unnecessary Editor/Author accounts)

### Server Security

- [ ] Set up UFW firewall (allow 80, 443, 22 only)
- [ ] Disable password SSH login (use keys only)
- [ ] Set up `fail2ban` to block brute force
- [ ] Enable automatic security updates

### Performance Before Launch

- [ ] Run [PageSpeed Insights](https://pagespeed.web.dev/) — target score > 80
- [ ] Enable WP-Optimize page caching
- [ ] Compress and WebP-convert all product images
- [ ] Test on mobile (WooCommerce responsive)
- [ ] Run [GTmetrix](https://gtmetrix.com/) and resolve any issues

### Legal (EU/SK)

- [ ] Cookie consent banner (GDPR compliant)
- [ ] Privacy Policy page (in all 5 languages)
- [ ] Terms & Conditions page
- [ ] Right of withdrawal notice (14 days, EU law)
- [ ] VAT configuration (Slovak OSS scheme for EU sales)
- [ ] GDPR data processing agreement with hosting provider
