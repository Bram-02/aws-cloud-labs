#!/bin/bash
# User data untuk Amazon Linux 2023 (pengganti versi yum / amazon-linux-extras / epel di panduan asli)
dnf install -y httpd stress-ng
systemctl enable --now httpd
echo "This is INSTANCE $(hostname)" > /var/www/html/index.html
