#!/bin/bash
# User data untuk Amazon Linux 2023 (pengganti versi yum / Amazon Linux 2 di panduan asli)
dnf install -y httpd
systemctl enable --now httpd
echo "This is INSTANCE $(hostname)" > /var/www/html/index.html
