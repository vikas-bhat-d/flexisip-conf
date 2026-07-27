# ==============================================================================
# DOCKERFILE FOR FLEXISIP ACCOUNT MANAGER (FAM / FlexiAPI)
# ==============================================================================
FROM php:8.2-fpm-bookworm

LABEL maintainer="Vikas Bhat D & Antigravity"
LABEL description="Linphone Flexisip Account Manager (Laravel FlexiAPI)"

ENV DEBIAN_FRONTEND=noninteractive

# Install system dependencies required by Laravel and Flexisip Account Manager
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    libpng-dev \
    libonig-dev \
    libxml2-dev \
    libzip-dev \
    libcurl4-openssl-dev \
    libicu-dev \
    zip \
    unzip \
    default-mysql-client \
    redis-tools \
    procps \
    && rm -rf /var/lib/apt/lists/*

# Install PHP extensions required by Laravel
RUN docker-php-ext-install pdo_mysql gd zip xml mbstring curl intl bcmath opcache

# Install Redis PHP extension via PECL
RUN pecl install redis && docker-php-ext-enable redis

# Install Composer globally
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Set working directory
WORKDIR /var/www/html

# Clone official Belledonne Communications Flexisip Account Manager repository from GitHub mirror
# Extract the Laravel FlexiAPI subfolder into the webroot (/var/www/html)
RUN git clone --depth 1 https://github.com/BelledonneCommunications/flexisip-account-manager.git /tmp/fam \
    && cp -r /tmp/fam/flexiapi/. /var/www/html/ \
    && rm -rf /tmp/fam

# Install Composer dependencies
RUN composer install --no-dev --optimize-autoloader --no-interaction

# Copy custom entrypoint script
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Set directory permissions for Laravel storage and cache
RUN chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php-fpm"]
