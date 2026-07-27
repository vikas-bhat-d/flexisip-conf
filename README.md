# Linphone Flexisip & Account Manager Ecosystem (Docker Compose Setup)

A complete, production-ready, modular Docker Compose deployment for setting up a private **Linphone VoIP Ecosystem** configured for IP address **`192.168.29.214`** with **Simple Password Authentication**.

## Architecture & Container Services

This project deploys 6 orchestrated containers inside an isolated Docker bridge network (`flexisip-net`):

```mermaid
graph TD
    Client[Linphone Client 192.168.29.214] -->|HTTPS Provisioning & API| Nginx[flexisip-web-proxy :80/:443]
    Client -->|SIP / SIPS / RTP| Proxy[flexisip-proxy-presence :5060/:5061]
    
    Proxy -->|Forward Group Calls| Conf[flexisip-conference-server :5062]
    Conf -->|Auth / Session| Redis[flexisip-redis :6379]
    Proxy -->|Auth & Routing Queries| FAM[flexisip-account-manager - FlexiAPI]
    Proxy -->|Session & Presence Storage| Redis
    
    Nginx -->|FastCGI / HTTP| FAM
    FAM -->|User Accounts & Simple Auth DB| DB[(flexisip-mariadb :3306)]
```

### The 3 Core Flexisip Images
1. **`flexisip-proxy-presence` (`./docker/flexisip`)**: The core SIP proxy and presence server. Handles client SIP registration, message routing, presence status monitoring (Online/Busy/Away), and authenticates users via HTTP requests to the Flexisip Account Manager.
2. **`flexisip-conference-server` (`./docker/flexisip-conference`)**: A dedicated, independent SFU (Selective Forwarding Unit) conference server image listening on port 5062. Decoupled from the core proxy to efficiently handle multi-party audio and video conference rooms.
3. **`flexisip-account-manager` (`./docker/fam`)**: A PHP 8.2 / Laravel application (FlexiAPI) managing user creation, remote provisioning URLs, QR code generation, and simple password authentication.

### Supporting Services
4. **`flexisip-mariadb`**: MariaDB database storing user accounts, credentials, and domain configurations.
5. **`flexisip-redis`**: High-performance cache for ephemeral SIP registrations, presence state pub/sub, and session data.
6. **`flexisip-web-proxy` (Nginx)**: Serves the Account Manager web interface and remote provisioning API endpoints to Linphone clients.

---

## Getting Started

### 1. Configuration (`.env`)
The IP address is pre-configured to **`192.168.29.214`** in the `.env` file. You can adjust ports, database passwords, or auth parameters directly in `.env`:
```ini
HOST_IP=192.168.29.214
SIP_DOMAIN=192.168.29.214
AUTH_METHOD=simple
```

### 2. Initialization & Verification
On Windows PowerShell, run the setup helper to verify dependencies and configuration syntax:
```powershell
.\scripts\init-setup.ps1
```

### 3. Building & Launching the Containers
To build the Docker images and start all 6 services in detached mode, run:
```powershell
docker compose up --build -d
```
Check that all containers are healthy and running:
```powershell
docker compose ps
```

---

## Simple Password Authentication & User Setup

This deployment is configured for **Simple Password Authentication**. When a Linphone client registers:
1. The client sends a SIP `REGISTER` request to `192.168.29.214:5060`.
2. `flexisip-proxy-presence` queries the Account Manager (`http://flexisip-account-manager/api/flexisip/auth`) to verify the user's password digest stored in MariaDB.
3. Upon success, the session is cached in Redis and the user becomes reachable.

### Creating Users via Flexisip Account Manager (CLI)
You can create new SIP accounts using Laravel artisan commands inside the account manager container:
```powershell
docker compose exec flexisip-account-manager php artisan account:create alice SimpleStrongPassword123! --domain=192.168.29.214
docker compose exec flexisip-account-manager php artisan account:create bob SimpleStrongPassword123! --domain=192.168.29.214
```

---

## Connecting Linphone Mobile & Desktop Clients

### Option A: Manual SIP Account Setup
In your Linphone application, add a new SIP account with:
- **Username**: `alice`
- **SIP Domain**: `192.168.29.214`
- **Password**: `SimpleStrongPassword123!`
- **Transport**: `UDP`, `TCP`, or `TLS` (Port 5060/5061)

### Option B: Remote Provisioning & QR Codes
Open your web browser and navigate to:
`http://192.168.29.214`

From the Flexisip Account Manager web dashboard, users can generate remote provisioning URLs and scan QR codes directly from the Linphone mobile app for instant automatic setup!

---

## Logs & Debugging

View real-time logs for individual components:
```powershell
# Core Proxy & Presence logs
docker compose logs -f flexisip-proxy

# Conference Server logs
docker compose logs -f flexisip-conference

# Flexisip Account Manager logs
docker compose logs -f flexisip-account-manager
```
To stop all services:
```powershell
docker compose down
```
