# Dockerfile para Laravel Backend
FROM php:8.2-fpm

# Instalar dependencias del sistema incluyendo OpenSSL
RUN apt-get update && apt-get install -y \
    git \
    curl \
    libpng-dev \
    libonig-dev \
    libxml2-dev \
    libzip-dev \
    libpq-dev \
    postgresql-client \
    zip \
    unzip \
    nginx \
    supervisor \
    libjpeg-dev \
    libfreetype6-dev \
    libwebp-dev \
    openssl \
    ca-certificates \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install pdo_pgsql pgsql mbstring exif pcntl bcmath gd zip \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Instalar Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Configurar directorio de trabajo
WORKDIR /var/www/html

# Copiar archivos de composer primero para aprovechar cache de Docker
COPY composer.json composer.lock ./
RUN composer install --no-scripts --no-autoloader --no-dev && composer clear-cache

# Copiar código fuente
COPY . .

# Ejecutar composer dump-autoload
RUN composer dump-autoload --optimize

# Crear directorios necesarios
RUN mkdir -p /var/log/supervisor \
    && mkdir -p /etc/nginx/ssl \
    && mkdir -p /var/www/html/storage/logs \
    && mkdir -p /var/www/html/bootstrap/cache

# Configurar permisos iniciales
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 755 /var/www/html/storage \
    && chmod -R 755 /var/www/html/bootstrap/cache

# Copiar configuraciones
COPY docker/nginx/default.conf /etc/nginx/sites-available/default
COPY docker/nginx/nginx.conf.dev /etc/nginx/nginx.conf.dev
COPY docker/nginx/nginx.conf.prod /etc/nginx/nginx.conf.prod
COPY docker/supervisor/supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh

# Dar permisos al script de entrada
RUN chmod +x /usr/local/bin/entrypoint.sh

# Exponer puertos
EXPOSE 80 443

# Comando de inicio con el script de entrada
CMD ["/usr/local/bin/entrypoint.sh"]