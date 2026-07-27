#!/usr/bin/env bash
set -e

echo "==================================================================="
echo "Linphone Flexisip & Account Manager Setup Initialization"
echo "Target IP Address: 192.168.29.214"
echo "==================================================================="

# Check Docker
if ! command -v docker &> /dev/null; then
    echo "[ERROR] Docker is not installed or not running."
    exit 1
fi
echo "[OK] Docker detected: $(docker --version)"

# Create .env file if not present
if [ ! -f .env ]; then
    echo "[INFO] Creating .env file from .env.example..."
    cp .env.example .env
    echo "[OK] .env file created!"
else
    echo "[OK] .env file already exists."
fi

# Validate compose file
echo "[INFO] Validating docker-compose.yml configuration..."
if docker compose config --quiet; then
    echo "[OK] docker-compose.yml syntax is valid!"
else
    echo "[ERROR] docker-compose.yml validation failed."
    exit 1
fi

echo ""
echo "To build and start all 6 Linphone services, run:"
echo "  docker compose up --build -d"
echo ""
echo "To check container status and logs, run:"
echo "  docker compose ps"
echo "  docker compose logs -f flexisip-proxy"
echo "  docker compose logs -f flexisip-account-manager"
echo ""
