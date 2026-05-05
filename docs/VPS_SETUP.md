# BlueprintPharm — Live VPS Deployment Guide 🚀

Táto dokumentácia ťa prevedie procesom ostrého nasadenia (Live Deployment) na čistý Ubuntu 22.04 VPS server. Tento setup je optimalizovaný na výkon a bezpečnosť podľa "industry best practices".

---

## 1. Príprava VPS (Ubuntu 22.04)

Prihlás sa na svoj VPS cez SSH ako `root` a spusti inštaláciu základných nástrojov:

```bash
# 1. Update systému
apt update && apt upgrade -y

# 2. Inštalácia Docker a Docker Compose
curl -fsSL https://get.docker.com | sh
apt install docker-compose-plugin git ufw fail2ban -y

# 3. Nastavenie Firewallu (UFW)
ufw allow OpenSSH
ufw allow http
ufw allow https
ufw enable
```

---

## 2. Klonovanie projektu a Konfigurácia

```bash
# 1. Vytvor zložku pre projekt
mkdir -p /opt/blueprintpharm
cd /opt/blueprintpharm

# 2. Naklonuj repozitár
git clone https://github.com/larsenevans/phr.git .

# 3. Priprav prostredie
cp .env.example .env
nano .env
```

> [!CAUTION]
> **Bezpečnostné upozornenie pre `.env`!**
> 1. Zmeň VŠETKY heslá (DB, WP Admin).
> 2. Vygeneruj nové soli z https://api.wordpress.org/secret-key/1.1/salt/ a vlož ich do `.env`.
> 3. Zmeň `WP_SITE_URL` na tvoju skutočnú doménu (napr. `https://blueprintpharm.sk`).

---

## 3. Security Hardening (Fail2ban)

Pripravili sme fail2ban pravidlá, ktoré ťa ochránia pred brute-force útokmi.

```bash
# Skopíruj konfigurácie na správne miesta v systéme
cp fail2ban/filter.d/wordpress-auth.conf /etc/fail2ban/filter.d/
cp fail2ban/jail.local /etc/fail2ban/

# Reštartuj fail2ban
systemctl restart fail2ban
systemctl enable fail2ban
```

Nginx je už predkonfigurovaný v `nginx/prod.conf` tak, aby blokoval prístup k `.env`, `xmlrpc.php` a skrytým `.git` priečinkom.

---

## 4. Prvé Spustenie (Deploy)

Na serveri sme vytvorili automatizačný skript `deploy.sh`. Tento skript stiahne najnovší kód, vytvorí zálohu databázy, reštartuje kontajnery s produkčnými obmedzeniami a vyčistí cache.

```bash
# Nastav spúšťacie práva pre skripty
chmod +x scripts/deploy.sh scripts/backup.sh scripts/healthcheck.sh

# Spusti deployment
./scripts/deploy.sh
```

`docker-compose.prod.yml` obsahuje:
*   **Obmedzenia CPU/RAM**, aby WordPress nezrútil server pri špičke.
*   **Log-rotáciu** (max 5 súborov, 50MB).
*   **MariaDB tuning** (`innodb_buffer_pool_size=512M`).
*   Mapovanie **PHP-FPM** (`zz-docker.conf`) optimalizované na vysokú prevádzku.

---

## 5. SSL / HTTPS Setup (Let's Encrypt)

Akonáhle ti beží Nginx a tvoja doména smeruje na IP adresu VPS, aktivuj SSL certifikát:

```bash
# Zastav na chvíľu Nginx, aby sa uvoľnil port 80
docker compose stop nginx

# Získaj certifikát (nahraď svojou doménou)
certbot certonly --standalone -d blueprintpharm.sk -d www.blueprintpharm.sk

# Prekopíruj certifikáty do projektu (alebo namapuj volume)
mkdir -p nginx/ssl
cp /etc/letsencrypt/live/blueprintpharm.sk/fullchain.pem nginx/ssl/
cp /etc/letsencrypt/live/blueprintpharm.sk/privkey.pem nginx/ssl/

# Vymeň 'localhost' v nginx/prod.conf za tvoju doménu a reštartuj
sed -i 's/${SITE_DOMAIN}/blueprintpharm.sk/g' nginx/prod.conf
cp nginx/prod.conf nginx/default.conf
docker compose up -d nginx
```

---

## 6. CI/CD cez GitHub Actions

Ak chceš, aby sa kód na server nasadil automaticky po tom, čo urobíš `git push` do `main` vetvy, postupuj podľa návodu v `deployment.md` a nastav v GitHube sekréty (`STAGING_HOST`, `STAGING_USER`, `STAGING_SSH_KEY`).

Pipeline automaticky spustí `./scripts/deploy.sh` na tvojom VPS.
