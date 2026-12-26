#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script with sudo: sudo bash setup-ec2.sh" >&2
  exit 1
fi

if [[ ! -f /etc/os-release ]]; then
  echo "Cannot identify the operating system; this script requires Ubuntu." >&2
  exit 1
fi

. /etc/os-release
if [[ "${ID:-}" != "ubuntu" ]]; then
  echo "Unsupported operating system: ${PRETTY_NAME:-unknown}. This script requires Ubuntu." >&2
  exit 1
fi

if [[ ! -f /tmp/site/index.html ]]; then
  echo "Website files not found at /tmp/site. Upload the site folder before running this script." >&2
  exit 1
fi

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx

install -d -o ubuntu -g www-data -m 0755 /var/www/ec2-website
cp -a /tmp/site/. /var/www/ec2-website/
chown -R ubuntu:www-data /var/www/ec2-website
find /var/www/ec2-website -type d -exec chmod 0755 {} \;
find /var/www/ec2-website -type f -exec chmod 0644 {} \;

cat > /etc/nginx/sites-available/ec2-website <<'NGINX'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    root /var/www/ec2-website;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location ~* \.(css|js|png|jpg|jpeg|gif|svg|ico|woff2?)$ {
        expires 7d;
        add_header Cache-Control "public";
        try_files $uri =404;
    }
}
NGINX

ln -sfn /etc/nginx/sites-available/ec2-website /etc/nginx/sites-enabled/ec2-website
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable --now nginx
systemctl reload nginx

echo "Deployment complete. Visit http://<your-ec2-public-ip>/"
