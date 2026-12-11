#!/bin/bash
# User data untuk Amazon Linux 2023 (pengganti versi yum / amazon-linux-extras php7.2 di panduan asli)
dnf install -y httpd wget php-fpm php-mysqli php-json php php-mbstring php-xml
systemctl enable --now php-fpm httpd
cd /var/www/html
wget https://www.phpmyadmin.net/downloads/phpMyAdmin-latest-all-languages.tar.gz
mkdir phpMyAdmin
tar xzf phpMyAdmin-latest-all-languages.tar.gz -C phpMyAdmin --strip-components=1
rm -f phpMyAdmin-latest-all-languages.tar.gz
cp phpMyAdmin/config.sample.inc.php phpMyAdmin/config.inc.php
