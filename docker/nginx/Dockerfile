FROM nginx:latest
ARG APP_SOURCE=hasaki-tech-hasaki-marketplace-747ec28ed4c0
# create SSL folder
RUN mkdir -p /etc/nginx/ssl
# Create key when build project
RUN openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/nginx/ssl/selfsigned.key \
    -out /etc/nginx/ssl/selfsigned.crt \
    -subj "/C=VN/ST=HCM/L=DistrictTanPhu/O=local-mp.hasaki.vn/CN=local-mp.hasaki.vn" \
    -addext "subjectAltName=DNS:local-mp.hasaki.vn,IP:127.0.0.1"
# Copy Nginx config file
COPY docker/nginx/nginx.conf /etc/nginx/nginx.conf
COPY docker/nginx/default.conf /etc/nginx/conf.d/default.conf
# Copy app source so nginx can serve /public assets
COPY ${APP_SOURCE}/ /var/www/html/

EXPOSE 80 443
CMD ["nginx", "-g", "daemon off;"]