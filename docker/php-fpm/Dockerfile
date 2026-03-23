# Build từ thư mục gốc repo: context = ., file -f docker/php-fpm/Dockerfile
# Thư mục chứa composer.json (docker-compose có thể override bằng build-arg).
ARG APP_SOURCE=hasaki-tech-hasaki-marketplace-747ec28ed4c0

# =========================
# Stage 1: php extension builder
# =========================
FROM php:7.2.34-fpm AS ext-builder

COPY --from=mlocati/php-extension-installer /usr/bin/install-php-extensions /usr/local/bin/

# Debian archive config cho image cũ
RUN sed -i 's|deb.debian.org/debian|archive.debian.org/debian|g' /etc/apt/sources.list \
    && sed -i 's|security.debian.org/debian-security|archive.debian.org/debian-security|g' /etc/apt/sources.list \
    && sed -i '/updates/d' /etc/apt/sources.list \
    && sed -i '/backports/d' /etc/apt/sources.list \
    && echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99no-check-valid-until

# Chỉ cài những gói cần để build extension
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    unzip \
    git \
    build-essential \
    pkg-config \
    libssl-dev \
    zlib1g-dev \
    libzip-dev \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    libwebp-dev \
    libmagickwand-dev \
    librdkafka-dev \
    libzstd-dev \
    liblz4-dev \
    libicu-dev \
    && rm -rf /var/lib/apt/lists/*

# Build/install PHP extensions cần cho runtime
RUN install-php-extensions \
    pdo_mysql \
    zip \
    opcache \
    redis-5.3.7 \
    gd \
    imagick \
    mongodb-1.9.0 \
    rdkafka-4.0.3 \
    intl \
    exif

# Build Phalcon
RUN cd /tmp \
    && curl -LO https://github.com/phalcon/cphalcon/archive/v3.4.5.tar.gz \
    && tar xf v3.4.5.tar.gz \
    && cd cphalcon-3.4.5/build \
    && ./install \
    && mkdir -p /build-output/extensions \
    && cp "$(php-config --extension-dir)/phalcon.so" /build-output/extensions/phalcon.so \
    && rm -rf /tmp/*

# Copy .so + toàn bộ conf.d (Composer trong vendor-builder cần ext được bật qua .ini)
RUN mkdir -p /build-output/php-ext /build-output/php-conf \
    && cp -a "$(php-config --extension-dir)/." /build-output/php-ext/ \
    && cp /usr/local/etc/php/conf.d/*.ini /build-output/php-conf/

# =========================
# Stage 2: composer vendor builder
# =========================
FROM php:7.2.34-fpm AS vendor-builder

ARG APP_SOURCE=hasaki-tech-hasaki-marketplace-747ec28ed4c0

COPY --from=composer:2.2.18 /usr/bin/composer /usr/local/bin/composer

WORKDIR /var/www/html

ENV COMPOSER_ALLOW_SUPERUSER=1 \
    COMPOSER_NO_INTERACTION=1 \
    COMPOSER_HOME=/tmp/composer

# Nếu app có composer plugin/script cần ext, nên copy ext từ stage 1 sang
COPY --from=ext-builder /build-output/php-ext/ /usr/local/lib/php/extensions/no-debug-non-zts-20170718/
COPY --from=ext-builder /build-output/extensions/phalcon.so /usr/local/lib/php/extensions/no-debug-non-zts-20170718/phalcon.so
COPY --from=ext-builder /build-output/php-conf/ /usr/local/etc/php/conf.d/

# Lib tối thiểu + git/unzip để các .so load được và Composer giải nén dist (tránh --ignore-platform-reqs → chọn bản pkg không tương PHP 7.2)
RUN sed -i 's|deb.debian.org/debian|archive.debian.org/debian|g' /etc/apt/sources.list \
    && sed -i 's|security.debian.org/debian-security|archive.debian.org/debian-security|g' /etc/apt/sources.list \
    && sed -i '/updates/d' /etc/apt/sources.list \
    && sed -i '/backports/d' /etc/apt/sources.list \
    && echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99no-check-valid-until \
    && apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        git \
        unzip \
        libzip4 \
        libpng16-16 \
        libjpeg62-turbo \
        libfreetype6 \
        libwebp6 \
        libx11-6 \
        libxpm4 \
        libmagickwand-6.q16-6 \
        libsnappy1v5 \
        librdkafka1 \
        libicu63 \
    && rm -rf /var/lib/apt/lists/*

RUN echo "extension=phalcon.so" > /usr/local/etc/php/conf.d/docker-php-ext-phalcon.ini

# Chỉ copy composer.json từ app; nếu có composer.lock trên host, thêm bước COPY lock riêng hoặc commit lock vào repo.
COPY ${APP_SOURCE}/composer.json ./composer.json

RUN if [ -f composer.lock ]; then \
        composer install \
            --no-dev \
            --prefer-dist \
            --no-progress \
            --no-scripts \
            --optimize-autoloader; \
    else \
        composer update \
            --no-dev \
            --prefer-dist \
            --no-progress \
            --no-scripts \
            --optimize-autoloader; \
    fi \
    && composer clear-cache

# =========================
# Stage 3: production runtime
# =========================
FROM php:7.2.34-fpm AS runtime

ARG APP_SOURCE=hasaki-tech-hasaki-marketplace-747ec28ed4c0

# Debian archive config cho image cũ
RUN sed -i 's|deb.debian.org/debian|archive.debian.org/debian|g' /etc/apt/sources.list \
    && sed -i 's|security.debian.org/debian-security|archive.debian.org/debian-security|g' /etc/apt/sources.list \
    && sed -i '/updates/d' /etc/apt/sources.list \
    && sed -i '/backports/d' /etc/apt/sources.list \
    && echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99no-check-valid-until

# Chỉ giữ runtime packages thực sự cần
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    unzip \
    mariadb-client \
    libzip4 \
    libpng16-16 \
    libjpeg62-turbo \
    libfreetype6 \
    libwebp6 \
    libx11-6 \
    libxpm4 \
    libmagickwand-6.q16-6 \
    librdkafka1 \
    libicu63 \
    libsnappy1v5 \
    tzdata \
    && rm -rf /var/lib/apt/lists/*

# Copy extension đã build từ stage 1 + conf.d (intl, gd, mongodb, …)
COPY --from=ext-builder /build-output/php-ext/ /usr/local/lib/php/extensions/no-debug-non-zts-20170718/
COPY --from=ext-builder /build-output/extensions/phalcon.so /usr/local/lib/php/extensions/no-debug-non-zts-20170718/phalcon.so
COPY --from=ext-builder /build-output/php-conf/ /usr/local/etc/php/conf.d/

RUN echo "extension=phalcon.so" > /usr/local/etc/php/conf.d/docker-php-ext-phalcon.ini

# Timezone
ENV TZ=Asia/Ho_Chi_Minh
RUN ln -snf /usr/share/zoneinfo/${TZ} /etc/localtime \
    && echo "${TZ}" > /etc/timezone

# App env
ENV COMPOSER_ALLOW_SUPERUSER=1 \
    COMPOSER_NO_INTERACTION=1 \
    PHP_IDE_CONFIG="serverName=local-mp.hasaki.vn"

WORKDIR /var/www/html

# Source app, sau đó ghi đè vendor + lock từ stage build (tránh vendor local trong context)
COPY ${APP_SOURCE}/ /var/www/html/
COPY --from=vendor-builder /var/www/html/vendor /var/www/html/vendor
COPY --from=vendor-builder /var/www/html/composer.lock /var/www/html/composer.lock

# Copy configs (đường dẫn tương đối context repo root)
COPY docker/php-fpm/www.conf /usr/local/etc/php-fpm.d/www.conf
COPY docker/php-fpm/php.ini /usr/local/etc/php/conf.d/custom.ini
COPY docker/php-fpm/opcache.ini /usr/local/etc/php/conf.d/opcache.ini
COPY docker/php-fpm/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh \
    && chmod +x /usr/local/bin/entrypoint.sh \
    && mkdir -p /var/log/php-fpm /var/www/html/storage /var/www/html/bootstrap/cache \
    && chown -R www-data:www-data /var/log/php-fpm /var/www/html/storage /var/www/html/bootstrap/cache

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php-fpm"]

EXPOSE 9000