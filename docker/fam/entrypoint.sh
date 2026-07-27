#!/bin/bash
set -e

echo "==================================================================="
echo "Starting Flexisip Account Manager (FlexiAPI) Initialization..."
echo "==================================================================="

# Wait for MariaDB database to become available
echo "Waiting for MariaDB ($DB_HOST:$DB_PORT) to be ready..."
until mysqladmin ping -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USERNAME" -p"$DB_PASSWORD" --silent; do
    echo "MariaDB is unavailable - sleeping 2s..."
    sleep 2
done
echo "MariaDB is ready!"

# Copy environment file if provided by docker mount or environment variables
if [ -f /var/www/html/.env ]; then
    echo "Using .env configuration file."
fi

# Ensure storage permissions
chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache

# Patch Account.php to support CLI console commands where HTTP request/space is null
sed -i "s/space()->account_default_password_algorithm->value/(space()?->account_default_password_algorithm?->value ?? 'SHA-256')/g" /var/www/html/app/Account.php || true

# Run Laravel database migrations (create user and auth tables)
echo "Running database migrations..."
php artisan migrate --force || echo "Migration notice: Tables may already exist or need inspection."

# Optimize and cache Laravel configurations
php artisan config:clear
php artisan route:clear

echo "==================================================================="
echo "Flexisip Account Manager ready! Starting service..."
echo "==================================================================="

# Execute passed command (default: php-fpm)
exec "$@"
