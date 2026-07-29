# Linphone & Flexisip Bare-Metal Installation Guide (Non-Docker)

This guide provides step-by-step instructions for installing and configuring the complete Flexisip stack natively on an **Ubuntu 24.04 LTS (Noble)** server without Docker. It includes critical fixes and configurations discovered during live troubleshooting to ensure the proxy, conference server, and remote provisioning work seamlessly together.

---

## 1. System Prerequisites

First, install the required base systems: Database, Cache, Web Server, and PHP.

```bash
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
    mariadb-server \
    redis-server \
    nginx \
    php8.2-fpm php8.2-mysql php8.2-xml php8.2-mbstring php8.2-curl php8.2-intl php8.2-bcmath \
    php8.2-redis php8.2-zip php8.2-gd \
    curl git unzip zip ca-certificates gnupg wget gettext-base
```

### Install Composer
```bash
curl -sS https://getcomposer.org/installer | php
sudo mv composer.phar /usr/local/bin/composer
```

---

## 2. Add Belledonne Communications Repository

Belledonne provides official APT repositories for Flexisip. We will add the repository and install the core proxy and the standalone conference server.

```bash
# Add Linphone Keyring
wget -qO- https://download.linphone.org/snapshots/ubuntu/keyring.gpg | \
    sudo gpg --dearmor -o /usr/share/keyrings/belledonne-archive-keyring.gpg

# Add APT Source for Ubuntu 24.04 (Noble)
echo 'Types: deb
URIs: https://download.linphone.org/snapshots/ubuntu/
Suites: noble
Architectures: amd64
Components: stable
Signed-By: /usr/share/keyrings/belledonne-archive-keyring.gpg' | sudo tee /etc/apt/sources.list.d/belledonne.sources

sudo apt-get update
sudo apt-get install -y bc-flexisip bc-flexisip-conference
```

---

## 3. Database Initialization

Secure your MariaDB installation and create the database for the Account Manager.

```bash
sudo mysql -u root -e "CREATE DATABASE flexisip_account_manager;"
sudo mysql -u root -e "CREATE USER 'flexisip_user'@'localhost' IDENTIFIED BY 'SimpleStrongPassword123!';"
sudo mysql -u root -e "GRANT ALL PRIVILEGES ON flexisip_account_manager.* TO 'flexisip_user'@'localhost';"
sudo mysql -u root -e "FLUSH PRIVILEGES;"
```

---

## 4. Flexisip Account Manager (FAM) Setup

Clone the official FlexiAPI, configure the environment, and build the Laravel app.

```bash
cd /var/www
sudo git clone --depth 1 https://github.com/BelledonneCommunications/flexisip-account-manager.git fam
sudo cp -r fam/flexiapi/. /var/www/html/fam
sudo rm -rf fam
cd /var/www/html/fam

# Set correct permissions for Nginx/PHP-FPM
sudo chown -R www-data:www-data /var/www/html/fam/storage /var/www/html/fam/bootstrap/cache
sudo chmod -R 775 /var/www/html/fam/storage /var/www/html/fam/bootstrap/cache

# Install PHP dependencies
sudo -u www-data composer install --no-dev --optimize-autoloader
```

### Configure `.env`
Copy `.env.example` to `.env` and configure the database and URLs.
```bash
sudo -u www-data cp .env.example .env
sudo -u www-data php artisan key:generate
```
Edit `.env`:
```ini
APP_URL=http://<YOUR_SERVER_IP>
APP_ROOT_HOST=<YOUR_SERVER_IP>
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=flexisip_account_manager
DB_USERNAME=flexisip_user
DB_PASSWORD=SimpleStrongPassword123!
REDIS_HOST=127.0.0.1
ACCOUNT_PROXY_REGISTRAR_ADDRESS=sip:<YOUR_SERVER_IP>:5060;transport=tcp
```

### Run Migrations & Create Admin
```bash
sudo -u www-data php artisan migrate --force
sudo -u www-data php artisan accounts:create-admin-account -u admin -p SecurePass123! -d <YOUR_SERVER_IP>
```

### Configure Nginx
Create an Nginx configuration file for FAM to route `/` and `/provisioning`.

```bash
sudo nano /etc/nginx/sites-available/fam.conf
```
```nginx
server {
    listen 80;
    server_name <YOUR_SERVER_IP>;
    root /var/www/html/fam/public;
    index index.php index.html;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/var/run/php/php8.2-fpm.sock;
    }
}
```
Enable the site:
```bash
sudo ln -s /etc/nginx/sites-available/fam.conf /etc/nginx/sites-enabled/
sudo systemctl restart nginx
```

---

## 5. Flexisip Core (Proxy) Configuration

Configure the core SIP proxy.

```bash
sudo nano /etc/flexisip/flexisip.conf
```

> [!IMPORTANT]
> **Authentication Bug Fix (From previous session):**
> Notice the `trusted-hosts=127.0.0.1` below. Without this, the Conference Server will be challenged for a password when trying to invite participants, resulting in `407 Proxy Authentication Required` and a failure to route conference calls!

```ini
[global]
log-level=message
aliases=<YOUR_SERVER_IP> localhost
transports=sip:0.0.0.0:5060;transport=udp sip:0.0.0.0:5060;transport=tcp

[module::Authentication]
enabled=true
auth-domains=<YOUR_SERVER_IP> localhost
trusted-hosts=127.0.0.1
db-implementation=soci
soci-backend=mysql
soci-connection-string=db='flexisip_account_manager' user='flexisip_user' password='SimpleStrongPassword123!' host='127.0.0.1' port='3306'
soci-password-request=select password, algorithm from passwords where account_id = (select id from accounts where username = :id and domain = :domain and activated = true)
available-algorithms=MD5 SHA-256

[module::Registrar]
enabled=true
reg-domains=<YOUR_SERVER_IP> localhost
db-implementation=redis
redis-server-domain=127.0.0.1
redis-server-port=6379

[module::Router]
enabled=true
fork-late=true

[module::Forward]
enabled=true
routes-config-path=/etc/flexisip/routes.conf
```

### Static Routing for Conferences
Tell the proxy to route conference requests to the local conference server on port 6064.
```bash
sudo nano /etc/flexisip/routes.conf
```
```ini
<sip:127.0.0.1:6064;transport=tcp>   request.uri.user contains 'conference'
```

---

## 6. Flexisip Conference Server Configuration

Configure the standalone SFU conference server.

```bash
sudo nano /etc/flexisip-conference/flexisip-conference.conf
```

> [!IMPORTANT]
> **Loopback Bug Fix (From previous session):**
> By default, setting `transport=sip:0.0.0.0:6064` causes the conference server to register itself into Redis as `0.0.0.0`. When the proxy reads this from Redis to route the call, it attempts to connect to *itself* rather than the conference server, yielding a `503 Service Unavailable`. Always bind to `127.0.0.1` so the proxy knows exactly where to find it.

```ini
[conference-server]
transport=sip:127.0.0.1:6064;transport=tcp
conference-factory-uris=sip:conference-factory@<YOUR_SERVER_IP>
conference-focus-uris=sip:conference-focus@<YOUR_SERVER_IP>
outbound-proxy=sip:127.0.0.1:5060;transport=tcp
audio-engine-mode=sfu
video-engine-mode=sfu
supported-media-types=audio video text
database-backend=mysql
database-connection-string=db='flexisip_account_manager' user='flexisip_user' password='SimpleStrongPassword123!' host='127.0.0.1' port='3306'

[module::Authorization]
enabled=true
auth-domains-mode=static
auth-domains=<YOUR_SERVER_IP> localhost

[module::Registrar]
db-implementation=redis
redis-server-domain=127.0.0.1
redis-server-port=6379
```

---

## 7. Starting the Services

Enable and start the Flexisip services using systemd.

```bash
sudo systemctl enable flexisip
sudo systemctl start flexisip

sudo systemctl enable flexisip-conference
sudo systemctl start flexisip-conference
```

---

## 8. Crucial Fix: Remote Provisioning XML Injection

> [!WARNING]
> **Provisioning Token Bug Fix:**
> The Account Manager generates XML configurations for Linphone. However, `parse_ini_string` drops configurations if semicolons (used in SIP URIs) are not wrapped in double quotes. Furthermore, Linphone will cache broken configurations unless `overwrite=true` is enabled on the backend.

To ensure your QR codes and Provisioning URLs successfully inject the SIP Proxy and the Conference Factory URI into the user's Linphone app, run this Laravel Tinker command in your FAM webroot:

```bash
cd /var/www/html/fam
sudo -u www-data php artisan tinker --execute="
\$s = App\Space::first();
\$s->custom_provisioning_overwrite_all = 1;
\$s->custom_provisioning_entries = \"[proxy_0]\nreg_proxy=\\\"<sip:YOUR_SERVER_IP:5060;transport=tcp>\\\"\nreg_route=\\\"<sip:YOUR_SERVER_IP:5060;transport=tcp>\\\"\nreg_sendregister=1\npublish=1\n\n[misc]\nconference_factory_uri=\\\"sip:conference-factory@YOUR_SERVER_IP\\\"\n\";
\$s->save();
echo 'Provisioning Fix Applied!';
"
```
*(Make sure to replace `YOUR_SERVER_IP` with your actual server IP).*

Your bare-metal setup is now fully configured and running perfectly!
