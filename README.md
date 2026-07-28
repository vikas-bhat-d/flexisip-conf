# Linphone Private Flexisip Server Stack

A complete, self-hosted, Docker-based private SIP server deployment for Linphone clients. This setup integrates official **Belledonne Communications** components into a clean microservices architecture, including the **Flexisip Core Proxy**, **Flexisip Conference Server**, **Flexisip Account Manager (FAM / FlexiAPI)**, **MariaDB**, and **Redis**.

---

## 🏛️ System Architecture & Services

The system is organized into 6 interconnected Docker containers defined in `docker-compose.yml`:

```
+-----------------------------------------------------------------------------------+
|                           LINPHONE CLIENT (Desktop / Mobile)                      |
+-----------------------------------------------------------------------------------+
         | (SIP Register / Call - TCP 5065)          | (HTTP Web UI / Provisioning - 80)
         v                                           v
+---------------------------------+         +---------------------------------------+
|  flexisip-proxy-presence        |         |  flexisip-web-proxy (Nginx)           |
|  (Flexisip Core 2.6+ - Port     |         |  (Serves static files & FastCGI)      |
|  5060 mapped to Host 5065)      |         +---------------------------------------+
+---------------------------------+                             |
         |                                                      v
         | (SIP Conference Routing)                 +---------------------------------------+
         v                                          |  flexisip-account-manager (FAM)       |
+---------------------------------+                 |  (Laravel FlexiAPI - Port 9000)       |
|  flexisip-conference            |                 +---------------------------------------+
|  (Standalone SFU Audio/Video)   |                             |
+---------------------------------+                             |
         |                                                      |
         +--------------------------+---------------------------+
                                    |
                                    v
            +-----------------------------------------------+
            |    DATABASE & CACHE LAYER                     |
            |    - mariadb (MySQL Auth & User Accounts)     |
            |    - redis (Registrar Cache & Sessions)       |
            +-----------------------------------------------+
```

### Container Breakdown
1. **`flexisip-mariadb`**: Stores user accounts, SHA-256 password hashes, domain spaces, and SIP credentials.
2. **`flexisip-redis`**: Caches active SIP registrations and Laravel user sessions.
3. **`flexisip-account-manager`**: Official Laravel FlexiAPI REST backend. Handles user registration, authentication, database migrations, and XML remote provisioning.
4. **`flexisip-proxy-presence`**: The main SIP server. Handles user authentication against MariaDB (`SOCI` MySQL plugin), caches registrations in Redis, and routes calls/presence messages.
5. **`flexisip-conference`**: Dedicated SFU server for multi-party audio and video group conferences.
6. **`flexisip-web-proxy`**: Nginx web server on port `80` that exposes the Account Manager web interface and provisioning endpoints to browsers and Linphone clients.

---

## 🚀 Quick Start & Lifecycle Commands

### 1. Build and Start the Setup
Open PowerShell or Terminal in this folder and run:
```powershell
docker compose up -d --build
```
*This downloads dependencies, builds the Account Manager from official GitHub sources, initializes the MariaDB database, runs automatic migrations, and starts all 6 servers.*

### 2. Check Container Health and Logs
To see the status of all containers:
```powershell
docker compose ps
```
To view real-time logs from the SIP proxy or Account Manager:
```powershell
docker compose logs -f flexisip-proxy
docker compose logs -f flexisip-account-manager
```

### 3. Restart Services After Making Changes
If you edit any configuration file in the `config/` directory, apply your changes by restarting the affected service:
```powershell
# Restart SIP Proxy after editing flexisip.conf
docker compose restart flexisip-proxy

# Restart Account Manager after editing .env
docker compose restart flexisip-account-manager

# Restart Nginx after editing default.conf
docker compose restart nginx
```

### 4. Completely Stop or Recreate the Stack
To stop and remove containers (preserving database data):
```powershell
docker compose down
```
To wipe everything (including database volumes) for a fresh rebuild:
```powershell
docker compose down -v
docker compose up -d --build --force-recreate
```

---

## 👤 Managing Accounts & Web UI

### Option A: The Web Admin Panel (Recommended)
You can manage users, view call statistics, and configure settings directly in your web browser:
1. Open your browser and navigate to: **`http://192.168.29.214/login`** *(Replace IP if your server IP changes)*.
2. Log in using your admin credentials:
   - **Username**: `vikas`
   - **Password**: `SimpleStrongPassword123!`
3. In the dashboard, you can create new users, activate/deactivate accounts, and generate QR codes.

### Option B: Command Line User Creation
To create admin or test user accounts directly from your terminal:
```powershell
docker compose exec flexisip-account-manager php artisan accounts:create-admin-account -u <username> -p <password> -d 192.168.29.214 --no-interaction
```
*Example:*
```powershell
docker compose exec flexisip-account-manager php artisan accounts:create-admin-account -u testuser -p SecretPass123! -d 192.168.29.214 --no-interaction
```

### Option C: Activating Unconfirmed Accounts
By security design in Belledonne's FlexiAPI, accounts created via web registration default to **inactive (`activated = 0`)** until approved. To instantly activate a user via database command:
```powershell
docker compose exec mariadb mysql -u flexisip_user -pSimpleStrongPassword123! -D flexisip_account_manager -e "UPDATE accounts SET activated = 1 WHERE username = 'testuser';"
```

---

## 📱 Connecting Your Linphone App

When configuring Linphone Desktop or Mobile to connect to your private server, use the following exact settings:

### Manual SIP Profile Configuration
In Linphone, select **"Use a SIP Account"** (or **"Manual Configuration"**) and enter:

| Field | What to enter | Why this value? |
| :--- | :--- | :--- |
| **Username** | `vikas` *(or `vikas2`)* | Your registered SIP username |
| **SIP Domain** | `192.168.29.214` | Your server's domain/IP space |
| **Password** | `SimpleStrongPassword123!` | Your account password |
| **Transport** | **TCP** | Most reliable protocol for local/docker SIP |
| **Registrar / Proxy** | `sip:192.168.29.214:5065;transport=tcp` | **Port 5065** maps to Docker container port 5060 |

> [!IMPORTANT]
> **Why port `5065`?** When running Linphone Desktop on the same Windows computer as Docker, Windows Linphone binds to local port `5060`. To prevent port collisions, Docker exposes the Flexisip proxy on port `5065`. Specifying `:5065` in the Registrar URI tells Linphone exactly where to route authentication requests!

### Automatic Remote Provisioning (QR Code / Link)
The Account Manager (FlexiAPI) allows users to scan a QR code or paste a URL to automatically configure their Linphone app with their username, password, and proxy settings.

#### 1. Server Configuration (Required ONCE)
By default, the global `proxy_0` configuration is empty or might be missing the `overwrite` flag. You must inject the proper proxy settings into the database so the generated XML contains the SIP routing information. Run this PHP script inside the FAM container to properly format the settings (using quotes to prevent INI parsing issues) and enable overwriting:
```powershell
docker compose exec flexisip-account-manager bash -c "php artisan tinker --execute=\"\$s = App\Space::first(); \$s->custom_provisioning_entries = \\\"[proxy_0]\nreg_proxy=\\\\\\\"<sip:192.168.29.214:5065;transport=tcp>\\\\\\\"\nreg_route=\\\\\\\"<sip:192.168.29.214:5065;transport=tcp>\\\\\\\"\nreg_sendregister=1\npublish=1\n\\\"; \$s->custom_provisioning_overwrite_all = 1; \$s->save(); echo 'Provisioning Fixed!';\""
```
*(Note: If the bash command throws syntax errors in your terminal, you can also set `custom_provisioning_overwrite_all` to `1` and add the `[proxy_0]` INI block directly in the FAM Web UI under Settings -> Spaces -> Custom Provisioning, making sure to wrap the `<sip...>` addresses in double quotes).*

#### 2. Provisioning Users
1. Log into the FAM Admin Panel (`http://192.168.29.214/`).
2. Go to **Accounts** -> Create or select a user account.
3. Generate a **Provisioning Token / QR Code**.
4. In the Linphone app, scan the QR code or paste the URL (e.g., `http://192.168.29.214/provisioning/XYZ123`).

> [!WARNING]
> Provisioning URLs/Tokens are **strictly one-time use** for security. If you test the URL in your browser or with `curl` first, it will be instantly consumed (returning a `404 Not Found` error thereafter), and it will fail to load in Linphone. Generate a fresh URL and provide it directly to the app.

---

## 🛠️ Configuration Directory Guide

All editable server configurations are isolated in the `config/` directory for simple maintenance and backups:

```
config/
├── fam/
│   └── .env                 <-- FlexiAPI Account Manager official environment variables
├── flexisip/
│   ├── flexisip.conf        <-- Flexisip Core Proxy main configuration (Auth, Redis, Transports)
│   └── routes.conf          <-- Conference server routing rules (module::Router)
└── nginx/
    └── default.conf         <-- Nginx reverse proxy rules and FastCGI webroot mounting
```

### Key Configuration Parameters to Know
* **Changing the Server IP (`192.168.29.214`)**:
  If you move this setup to another machine or change your local network IP:
  1. Open `config/fam/.env` and update `APP_URL`, `APP_ROOT_HOST`, `APP_SIP_DOMAIN`, and `ACCOUNT_PROXY_REGISTRAR_ADDRESS`.
  2. Open `config/flexisip/flexisip.conf` and update `aliases` and `auth-domains`.
  3. Run:
     ```powershell
     docker compose exec flexisip-account-manager php artisan spaces:import-configuration-from-dot-env <NEW_IP> --no-interaction
     docker compose restart
     ```
* **Password Hashing Algorithm**:
  In `config/flexisip/flexisip.conf`, authentication algorithms are defined under `[module::Authentication]`:
  ```ini
  available-algorithms=MD5 SHA-256
  ```
  *This ensures compatibility with both standard MD5 SIP challenges and secure SHA-256 hashes generated by FlexiAPI.*

---

## 🔍 Troubleshooting & Common Fixes

| Symptom | Cause | Solution |
| :--- | :--- | :--- |
| **`401 Unauthorized` / `403 Forbidden` during SIP Login** | Account is not marked as active in DB, or algorithm mismatch | 1. Ensure `available-algorithms=MD5 SHA-256` is in `flexisip.conf`.<br>2. Activate account in DB: `UPDATE accounts SET activated = 1 WHERE username = 'vikas';` |
| **Web UI returns `503 Service Unavailable`** | `APP_ROOT_HOST` is missing or mismatched in `.env` | Ensure `APP_ROOT_HOST=192.168.29.214` is set in `config/fam/.env` and matches the URL in your browser bar. |
| **Web UI returns `404 Not Found` without styling** | Nginx cannot read Laravel `/public` folder | Fixed via shared volume `fam_webroot:/var/www/html`. If rebuilding, run `docker compose up -d --force-recreate nginx`. |
| **Linphone cannot connect (Timeout / No response)** | Port collision or wrong port specified | 1. Ensure you specify `:5065` in your Registrar URI.<br>2. Verify Windows Firewall allows inbound TCP/UDP on port 5065. |
| **Provisioning link returns 404 Not Found** | The token was already consumed | Tokens are strictly single-use. Generate a fresh link/QR code in the FAM Admin panel and do not test it in your browser/curl first. |
| **Provisioning link doesn't configure SIP proxy** | DB is missing `[proxy_0]` config or `overwrite=true` | Run the `php artisan tinker` injection script provided in the "Automatic Remote Provisioning" section. |
| **`Command "account:create" is ambiguous` in CLI** | Wrong Laravel console command syntax | Always use plural `accounts:create-admin-account` in FlexiAPI. |
