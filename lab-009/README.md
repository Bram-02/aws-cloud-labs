# Lab-009 — Standalone RDS Instance Running MySQL

Tingkat kesulitan: 2 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Membuat database **Amazon RDS for MySQL** yang berdiri sendiri (tanpa Multi-AZ dan read replica), lalu membuktikan database itu bisa dipakai melalui **phpMyAdmin** yang berjalan di sebuah EC2 (Apache + PHP) di VPC yang sama. RDS dibuat **tidak bisa diakses publik**; hanya EC2 yang diizinkan masuk ke port 3306 melalui security group.

## Diagram Arsitektur

![lab-009-arch-01](images/lab-009-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Amazon RDS | Layanan database relasional terkelola: AWS mengurus instalasi, patch, storage, dan backup | MySQL 8.4.11, db.t4g.micro, 20 GiB gp2 |
| DB subnet group | Kumpulan subnet (minimal di 2 AZ) yang boleh dipakai RDS | dibuat otomatis dari pub-a + pub-b |
| Endpoint | Nama DNS tetap untuk terhubung ke RDS (IP bisa berubah) | `lab009.cfwscwiqunc2.ap-southeast-2.rds.amazonaws.com:3306` |
| Public access = No | RDS tidak mendapat IP publik; hanya bisa dijangkau dari dalam VPC | koneksi hanya dari EC2 |
| Security group RDS | Firewall RDS; port 3306 dibuka hanya untuk sumber tertentu | `lab009sg`: 3306 dari 192.168.10.167/32 |
| phpMyAdmin | Aplikasi web PHP untuk mengelola MySQL lewat browser | versi 5.2.3 di EC2 |

## Rancangan

| Resource | Nama | Detail |
| --- | --- | --- |
| VPC | lab-009 | 192.168.0.0/16 (vpc-015f00421660b15ce) |
| Subnet | pub-a | ap-southeast-2a, 192.168.10.0/24, auto-assign public IP |
| Subnet | pub-b | ap-southeast-2b, 192.168.20.0/24, auto-assign public IP |
| Internet Gateway | lab-009 | igw-0ccfa85c30fdb27eb |
| RDS | lab009 | MySQL 8.4.11, AZ 2a, database awal `lab009` |
| EC2 | lab-009 | t3.micro, Amazon Linux 2023, pub-a (AZ yang sama dengan RDS) |

## Langkah-langkah

### Step 1 — VPC, dua subnet publik, IGW, route table

RDS mewajibkan DB subnet group yang mencakup minimal dua AZ, walaupun instance-nya hanya di satu AZ. Karena itu dibuat dua subnet di AZ yang berbeda.

![lab-009-scrn-01](images/lab-009-scrn-01.png)
_Gambar 1. Form Create VPC lab-009 (192.168.0.0/16)._

![lab-009-scrn-02](images/lab-009-scrn-02.png)
_Gambar 2. VPC lab-009 dibuat; main route table rtb-0fd4ef35d70452c43._

![lab-009-scrn-03](images/lab-009-scrn-03.png)
_Gambar 3. Subnet pub-a (2a, 192.168.10.0/24) dan pub-b (2b, 192.168.20.0/24)._

![lab-009-scrn-04](images/lab-009-scrn-04.png)
_Gambar 4. Auto-assign public IPv4 diaktifkan._

![lab-009-scrn-05](images/lab-009-scrn-05.png)
_Gambar 5. Attach IGW igw-0ccfa85c30fdb27eb ke VPC lab-009._

![lab-009-scrn-06](images/lab-009-scrn-06.png)
_Gambar 6. IGW lab-009 berstatus Attached._

![lab-009-scrn-07](images/lab-009-scrn-07.png)
_Gambar 7. Edit routes: 0.0.0.0/0 → IGW._

![lab-009-scrn-08](images/lab-009-scrn-08.png)
_Gambar 8. Main route table: route ke IGW aktif._

![lab-009-scrn-09](images/lab-009-scrn-09.png)
_Gambar 9. pub-a dan pub-b di-associate eksplisit ke main route table._

### Step 2 — Membuat RDS MySQL (Full configuration, Free tier)

Pada akun Free plan, engine default di halaman Create database adalah Aurora PostgreSQL (hanya Express configuration). Engine harus diganti ke **MySQL** terlebih dahulu, lalu dipilih **Full configuration** (setara *Standard create* di panduan dosen) agar VPC, security group, AZ, dan nama database bisa diatur.

| Opsi | Nilai |
| --- | --- |
| Template / deployment | Free tier · Single-AZ |
| Engine | MySQL Community 8.4.11 |
| DB instance identifier | lab009 |
| Master username / password | admin / 12345678 (hanya untuk lab) |
| Instance class / storage | db.t4g.micro · gp2 20 GiB, autoscaling off |
| Connectivity | VPC lab-009, DB subnet group baru, Public access **No**, SG baru `lab009sg`, AZ ap-southeast-2a |
| Additional configuration | Initial database `lab009`, automated backup **off**, deletion protection off |

![lab-009-scrn-10](images/lab-009-scrn-10.png)
_Gambar 10. Template Free tier (MySQL, Full configuration)._

![lab-009-scrn-11](images/lab-009-scrn-11.png)
_Gambar 11. Single-AZ DB instance deployment._

![lab-009-scrn-12](images/lab-009-scrn-12.png)
_Gambar 12. Settings: MySQL 8.4.11, identifier lab009, master user admin, password self managed._

![lab-009-scrn-13](images/lab-009-scrn-13.png)
_Gambar 13. Storage gp2 20 GiB, storage autoscaling dimatikan._

![lab-009-scrn-14](images/lab-009-scrn-14.png)
_Gambar 14. Connectivity: VPC lab-009, DB subnet group baru, Public access No, SG baru lab009sg, AZ ap-southeast-2a._

![lab-009-scrn-15](images/lab-009-scrn-15.png)
_Gambar 15. RDS Proxy tidak dipakai; certificate authority default._

![lab-009-scrn-16](images/lab-009-scrn-16.png)
_Gambar 16. Monitoring: Database Insights Standard, Enhanced Monitoring mati._

![lab-009-scrn-17](images/lab-009-scrn-17.png)
_Gambar 17. Additional configuration: initial database name lab009, automated backup dimatikan._

![lab-009-scrn-18](images/lab-009-scrn-18.png)
_Gambar 18. Deletion protection dimatikan._

![lab-009-scrn-19](images/lab-009-scrn-19.png)
_Gambar 19. RDS lab009 berstatus Creating (db.t4g.micro)._

### Step 3 — EC2 dengan Apache, PHP, dan phpMyAdmin

User data dosen memakai `yum` dan `amazon-linux-extras install php7.2` (Amazon Linux 2). Di lab ini dipakai Amazon Linux 2023, sehingga user data diganti dengan [files/user-data.sh](files/user-data.sh), yang juga langsung mengekstrak phpMyAdmin ke `/var/www/html/phpMyAdmin`.

```bash
#!/bin/bash
dnf install -y httpd wget php-fpm php-mysqli php-json php php-mbstring php-xml
systemctl enable --now php-fpm httpd
cd /var/www/html
wget https://www.phpmyadmin.net/downloads/phpMyAdmin-latest-all-languages.tar.gz
mkdir phpMyAdmin
tar xzf phpMyAdmin-latest-all-languages.tar.gz -C phpMyAdmin --strip-components=1
rm -f phpMyAdmin-latest-all-languages.tar.gz
cp phpMyAdmin/config.sample.inc.php phpMyAdmin/config.inc.php
```

![lab-009-scrn-20](images/lab-009-scrn-20.png)
_Gambar 20. Security group lab009-web-sg (VPC lab-009): SSH 22 dan HTTP 80 dari 0.0.0.0/0._

![lab-009-scrn-21](images/lab-009-scrn-21.png)
_Gambar 21. lab009-web-sg dibuat (sg-07f1cb3c603107f5b)._

![lab-009-scrn-22](images/lab-009-scrn-22.png)
_Gambar 22. Launch EC2: key pair lab-009, subnet pub-a (AZ 2a, sama dengan RDS), public IP Enable, SG lab009-web-sg._

![lab-009-scrn-23](images/lab-009-scrn-23.png)
_Gambar 23. User data versi Amazon Linux 2023 (dnf + PHP + phpMyAdmin)._

![lab-009-scrn-24](images/lab-009-scrn-24.png)
_Gambar 24. File lab-009.pem dipindah dan dikunci dengan icacls._

![lab-009-scrn-25](images/lab-009-scrn-25.png)
_Gambar 25. Instance i-023b755c81932cc54 berhasil di-launch._

![lab-009-scrn-26](images/lab-009-scrn-26.png)
_Gambar 26. Detail EC2: public 13.211.108.203, private 192.168.10.167._

### Step 4 — Membuka akses MySQL dari EC2 di `lab009sg`

RDS otomatis membuat rule 3306 dari IP publik laptop (140.213.28.17/32). Rule itu tidak berguna karena RDS tidak publik, sehingga diganti menjadi **MYSQL/Aurora 3306 dari private IP EC2 (192.168.10.167/32)**.

![lab-009-scrn-27](images/lab-009-scrn-27.png)
_Gambar 27. RDS lab009 Available._

![lab-009-scrn-28](images/lab-009-scrn-28.png)
_Gambar 28. Endpoint RDS: lab009.cfwscwiqunc2.ap-southeast-2.rds.amazonaws.com:3306._

![lab-009-scrn-29](images/lab-009-scrn-29.png)
_Gambar 29. lab009sg (sg-09078e3fe48ac0582) awalnya hanya mengizinkan IP laptop (140.213.28.17/32)._

![lab-009-scrn-30](images/lab-009-scrn-30.png)
_Gambar 30. Edit inbound lab009sg: MYSQL/Aurora 3306 dari 192.168.10.167/32 (private IP EC2)._

![lab-009-scrn-31](images/lab-009-scrn-31.png)
_Gambar 31. Rule inbound lab009sg tersimpan._

### Step 5 — Menambahkan `lab009sg` ke EC2

Sesuai panduan dosen, `lab009sg` juga dipasang ke EC2, sehingga EC2 memiliki dua security group: `lab009-web-sg` (SSH/HTTP) dan `lab009sg`.

![lab-009-scrn-32](images/lab-009-scrn-32.png)
_Gambar 32. lab009sg ditambahkan ke EC2 (bersama lab009-web-sg)._

### Step 6 — Konfigurasi phpMyAdmin

```bash
cd /var/www/html/phpMyAdmin
sudo sed -i "s/'localhost'/'lab009.cfwscwiqunc2.ap-southeast-2.rds.amazonaws.com'/" config.inc.php
sudo sed -i "s/\$cfg\['blowfish_secret'\] = ''/\$cfg['blowfish_secret'] = '$(openssl rand -hex 16)'/" config.inc.php
grep -n "host\|blowfish_secret" config.inc.php
```

![lab-009-scrn-33](images/lab-009-scrn-33.png)
_Gambar 33. Halaman login phpMyAdmin di http://13.211.108.203/phpMyAdmin._

![lab-009-scrn-34](images/lab-009-scrn-34.png)
_Gambar 34. SSH: localhost diganti endpoint RDS dan blowfish_secret diisi di config.inc.php._

## Pengujian & Validasi

![lab-009-scrn-35](images/lab-009-scrn-35.png)
_Gambar 35. Login phpMyAdmin berhasil: server RDS via TCP/IP, MySQL 8.4.11, user admin@192.168.10.167._

![lab-009-scrn-36](images/lab-009-scrn-36.png)
_Gambar 36. Database lab009 terlihat (belum ada tabel)._

| Uji | Hasil | Arti |
| --- | --- | --- |
| Halaman phpMyAdmin | ✅ tampil di `http://13.211.108.203/phpMyAdmin` | Apache + PHP 8.6 + phpMyAdmin 5.2.3 berjalan |
| Login admin / 12345678 | ✅ berhasil | Kredensial master RDS benar |
| Server tujuan | ✅ `lab009.cfwscwiqunc2…rds.amazonaws.com via TCP/IP`, MySQL 8.4.11 | phpMyAdmin terhubung ke RDS, bukan MySQL lokal |
| User koneksi | ✅ `admin@192.168.10.167` | Koneksi datang dari private IP EC2, sesuai rule `lab009sg` |
| Database awal | ✅ `lab009` ada | *Initial database name* saat pembuatan RDS bekerja |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | RDS `lab009` | Deleted, **tanpa final snapshot** |
| 2 | EC2 `lab-009` | Terminated |
| 3 | DB subnet group `default-vpc-015f00421660b15ce` | Deleted |
| 4 | Security group `lab009sg`, `lab009-web-sg` | Deleted |
| 5 | Key pair `lab-009` + file `.pem` lokal | Deleted |
| 6 | VPC `lab-009` (+ subnet, IGW, route table) | Deleted |
| 7 | RDS manual snapshots | 0 |

![lab-009-scrn-37](images/lab-009-scrn-37.png)
_Gambar 37. Delete RDS tanpa final snapshot._

![lab-009-scrn-38](images/lab-009-scrn-38.png)
_Gambar 38. RDS lab009 Deleting._

![lab-009-scrn-39](images/lab-009-scrn-39.png)
_Gambar 39. Terminate EC2 lab-009._

![lab-009-scrn-40](images/lab-009-scrn-40.png)
_Gambar 40. Databases (0)._

![lab-009-scrn-41](images/lab-009-scrn-41.png)
_Gambar 41. DB subnet group default-vpc-015f00421660b15ce dihapus._

![lab-009-scrn-42](images/lab-009-scrn-42.png)
_Gambar 42. EC2 lab-009 Terminated._

![lab-009-scrn-43](images/lab-009-scrn-43.png)
_Gambar 43. lab009sg dan lab009-web-sg dihapus (daftar perlu di-refresh)._

![lab-009-scrn-44](images/lab-009-scrn-44.png)
_Gambar 44. Key pair lab-009 dihapus._

![lab-009-scrn-45](images/lab-009-scrn-45.png)
_Gambar 45. File lab-009.pem dihapus dari laptop._

![lab-009-scrn-46](images/lab-009-scrn-46.png)
_Gambar 46. VPC lab-009 dihapus (+3 resource lain); tersisa default VPC._

![lab-009-scrn-47](images/lab-009-scrn-47.png)
_Gambar 47. Manual snapshots RDS (0)._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| *Full configuration* tidak bisa dipilih | Engine default Aurora PostgreSQL hanya mendukung Express configuration di Free plan | Pilih engine **MySQL** dulu, baru Full configuration |
| Setelah memilih MySQL, metode otomatis *Easy create* | Default console | Ganti ke Full configuration agar VPC/SG/AZ bisa diatur |
| Template *Standard classes* di panduan tidak tersedia | Template Free tier memaksa kelas burstable | Pakai db.t4g.micro |
| Muncul baris rule kosong saat edit inbound | Klik *Add rule* tanpa diisi | Hapus baris kosong sebelum Save |
| Dialog delete RDS otomatis mencentang *Create final snapshot* | Default AWS | Hapus centang agar tidak ada snapshot berbayar yang tertinggal |
| User data panduan memakai yum/amazon-linux-extras php7.2 | Ditulis untuk Amazon Linux 2 | User data baru untuk Amazon Linux 2023 (`dnf`, PHP 8) |

## Kesimpulan

Amazon RDS memudahkan penyediaan database MySQL: dalam beberapa menit database siap dipakai tanpa instalasi server, dan diakses melalui **endpoint** DNS. Dengan *Public access = No* dan security group yang hanya membuka port 3306 untuk private IP EC2, database terlindungi dari internet; aplikasi (phpMyAdmin di EC2) menjadi satu-satunya jalur akses. Lab ini juga menunjukkan pentingnya membersihkan resource dengan benar, termasuk tidak menyisakan final snapshot dan DB subnet group.
