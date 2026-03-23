#!/bin/bash
set -e

APP_USER="root"
APP_GROUP="www-data"

echo "[ENTRYPOINT] Current dir: $(pwd)"

# Lấy owner của thư mục hiện tại (WORKDIR đã là /var/www/html)
current_uid=$(stat -c "%u" .)
current_gid=$(stat -c "%g" .)

target_uid=$(id -u $APP_USER)
target_gid=$(id -g $APP_GROUP)

echo "[ENTRYPOINT] Owner hiện tại: UID=$current_uid GID=$current_gid"
echo "[ENTRYPOINT] Owner mong muốn: UID=$target_uid GID=$target_gid"

# Chỉ chown nếu khác UID/GID (tránh tốn thời gian)
if [ "$current_uid" != "$target_uid" ] || [ "$current_gid" != "$target_gid" ]; then
    echo "[ENTRYPOINT] Fixing permissions..."
    chown -R $APP_USER:$APP_GROUP .
    chmod -R 775 .
else
    echo "[ENTRYPOINT] Quyền đã chuẩn, không cần sửa."
fi
# set permissions cho các thư mục quan trọng
chown -R www-data:www-data /var/www/html/public/images &&
chown -R www-data:www-data /var/www/html/public/documents &&
chown -R www-data:www-data /var/www/html/public/temp &&
chown -R www-data:www-data /var/www/html/public/ckfinder &&
chown -R www-data:www-data /var/www/html/public/static/files

# Đảm bảo thư mục xdebug tồn tại và có quyền phù hợp
mkdir -p /var/www/html/xdebug
chown www-data:www-data /var/www/html/xdebug
chmod 777 /var/www/html/xdebug

# Hiển thị quyền thư mục
ls -ld .

echo "[ENTRYPOINT] Done. Starting main process..."
exec "$@"
