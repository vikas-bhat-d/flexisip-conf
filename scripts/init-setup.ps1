# ==============================================================================
# LINPHONE FLEXISIP DOCKER SETUP - WINDOWS POWERSHELL INITIALIZATION
# ==============================================================================

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "Linphone Flexisip & Account Manager Setup Initialization" -ForegroundColor Cyan
Write-Host "Target IP Address: 192.168.29.214" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan

# Check if Docker is running
try {
    $dockerVersion = docker --version
    Write-Host "[OK] Docker detected: $dockerVersion" -ForegroundColor Green
} catch {
    Write-Host "[ERROR] Docker is not installed or not running. Please start Docker Desktop." -ForegroundColor Red
    exit 1
}

# Create .env file if it doesn't exist
if (!(Test-Path -Path ".\.env")) {
    Write-Host "[INFO] Creating .env file from .env.example..." -ForegroundColor Yellow
    Copy-Item -Path ".\.env.example" -Destination ".\.env"
    Write-Host "[OK] .env file created!" -ForegroundColor Green
} else {
    Write-Host "[OK] .env file already exists." -ForegroundColor Green
}

# Validate Docker Compose syntax
Write-Host "[INFO] Validating docker-compose.yml configuration..." -ForegroundColor Yellow
$configCheck = docker compose config --quiet
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] docker-compose.yml syntax is valid!" -ForegroundColor Green
} else {
    Write-Host "[ERROR] docker-compose.yml validation failed. Check syntax." -ForegroundColor Red
    exit 1
}

Write-Host "`nTo build and start all 6 Linphone services, run:" -ForegroundColor Cyan
Write-Host "  docker compose up --build -d`n" -ForegroundColor White

Write-Host "To check container status and logs, run:" -ForegroundColor Cyan
Write-Host "  docker compose ps" -ForegroundColor White
Write-Host "  docker compose logs -f flexisip-proxy" -ForegroundColor White
Write-Host "  docker compose logs -f flexisip-account-manager`n" -ForegroundColor White
