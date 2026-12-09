# Lab-005 — HTTP Load Balancer (Application Load Balancer)

Tingkat kesulitan: 1 · Tanggal: 9 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Menjalankan dua web server Apache di **dua Availability Zone** berbeda, lalu menaruh **Application Load Balancer (ALB)** di depannya untuk membagi request secara bergantian dan otomatis berhenti mengirim request ke server yang mati.

## Diagram Arsitektur

![lab-005-arch-01](images/lab-005-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Elastic Load Balancing | Layanan AWS untuk membagi trafik ke banyak target | 3 jenis utama: Application, Network, Gateway (+ Classic lama) |
| Application Load Balancer | Load balancer layer 7 (HTTP/HTTPS) — bisa routing berdasarkan URL/host | `lab-005-alb`, internet-facing |
| Listener | Port/protokol yang "didengar" ALB beserta aturannya | HTTP:80 → forward ke `lab-005-tg` |
| Target group | Daftar target (instance) + health check | `lab-005-tg`: web-A, web-B, HTTP:80, path `/` |
| Health check | ALB rutin memanggil `/` di tiap target; yang gagal ditandai Unhealthy dan tidak dikirimi request | dibuktikan dengan menghentikan web-A |
| Multi-AZ | ALB wajib di minimal 2 AZ; server di AZ berbeda → tahan gangguan satu AZ | subnet-A (2a), subnet-B (2b) |
| User data | Script yang dijalankan otomatis saat instance pertama kali boot | memasang Apache + halaman hostname ([files/user-data.sh](files/user-data.sh)) |

## Langkah-langkah

### Step 1 — VPC dan dua subnet public

| Resource | Nilai | ID |
| --- | --- | --- |
| VPC | `lab-005`, 192.168.0.0/16 | vpc-002c8373c2631354a |
| subnet-A | 192.168.100.0/24, ap-southeast-2a, auto-assign public IP | subnet-0d0a3d6578c2fe86f |
| subnet-B | 192.168.200.0/24, ap-southeast-2b, auto-assign public IP | subnet-0122db5e878810f96 |

![lab-005-scrn-01](images/lab-005-scrn-01.png)
_Gambar 1. Form Create VPC lab-005._

![lab-005-scrn-02](images/lab-005-scrn-02.png)
_Gambar 2. VPC lab-005 dibuat; main route table rtb-014791c23aaa6629d._

![lab-005-scrn-03](images/lab-005-scrn-03.png)
_Gambar 3. subnet-A dan subnet-B dibuat._

![lab-005-scrn-04](images/lab-005-scrn-04.png)
_Gambar 4. Auto-assign public IPv4 untuk subnet-A._

![lab-005-scrn-05](images/lab-005-scrn-05.png)
_Gambar 5. Auto-assign public IPv4 untuk subnet-B._

### Step 2 — Internet Gateway

![lab-005-scrn-06](images/lab-005-scrn-06.png)
_Gambar 6. IGW lab-005 (igw-026b6aa258ed66bb6) Attached ke VPC lab-005._

### Step 3 — Ubah main route table

Sesuai panduan, yang diubah adalah **main route table** VPC lab-005 (bukan route table baru): tambah `0.0.0.0/0 → IGW`, lalu associate kedua subnet.

![lab-005-scrn-07](images/lab-005-scrn-07.png)
_Gambar 7. Sempat membuka main route table milik default VPC (172.31.0.0/16) — dibatalkan (lihat Kendala)._

![lab-005-scrn-08](images/lab-005-scrn-08.png)
_Gambar 8. Resource map VPC lab-005: subnet-A di 2a, subnet-B di 2b, main route table rtb-014791c23aaa6629d._

![lab-005-scrn-09](images/lab-005-scrn-09.png)
_Gambar 9. Main route table lab-005 sebelum diubah: hanya 192.168.0.0/16 → local._

![lab-005-scrn-10](images/lab-005-scrn-10.png)
_Gambar 10. Route 0.0.0.0/0 → igw-026b6aa258ed66bb6 ditambahkan._

![lab-005-scrn-11](images/lab-005-scrn-11.png)
_Gambar 11. Kedua subnet di-associate eksplisit ke main route table._

### Step 4 — Launch dua web server

| | web-A | web-B |
| --- | --- | --- |
| AMI / type | Amazon Linux 2023, t3.micro | Amazon Linux 2023, t3.micro |
| Subnet / AZ | subnet-A / ap-southeast-2a | subnet-B / ap-southeast-2b |
| Key pair | `lab-005` | `lab-005` |
| Security group | `web-sg` (baru): SSH 22 + HTTP 80 dari 0.0.0.0/0 | `web-sg` (existing) |
| Public / private IP | 3.107.196.243 / 192.168.100.91 | 13.211.171.170 / 192.168.200.6 |
| Instance ID | i-06747cbe5a9b45f36 | i-0502a876dbeecfb5d |

User data (Amazon Linux 2023):

```bash
#!/bin/bash
dnf install -y httpd
systemctl enable --now httpd
echo "This is INSTANCE $(hostname)" > /var/www/html/index.html
```

![lab-005-scrn-12](images/lab-005-scrn-12.png)
_Gambar 12. web-A: subnet-A, public IP Enable, web-sg (SSH + HTTP)._

![lab-005-scrn-13](images/lab-005-scrn-13.png)
_Gambar 13. User data pemasang Apache._

![lab-005-scrn-14](images/lab-005-scrn-14.png)
_Gambar 14. Launch web-B._

![lab-005-scrn-15](images/lab-005-scrn-15.png)
_Gambar 15. Gagal: "security group 'web-sg' already exists" (lihat Kendala)._

![lab-005-scrn-16](images/lab-005-scrn-16.png)
_Gambar 16. Perbaikan: Select existing security group → web-sg, subnet-B._

![lab-005-scrn-17](images/lab-005-scrn-17.png)
_Gambar 17. web-B berhasil di-launch._

![lab-005-scrn-18](images/lab-005-scrn-18.png)
_Gambar 18. web-A (2a) dan web-B (2b) Running, 3/3 checks, web-sg._

![lab-005-scrn-19](images/lab-005-scrn-19.png)
_Gambar 19. Detail web-A._

![lab-005-scrn-20](images/lab-005-scrn-20.png)
_Gambar 20. Detail web-B._

![lab-005-scrn-21](images/lab-005-scrn-21.png)
_Gambar 21. http://3.107.196.243 → "This is INSTANCE ip-192-168-100-91…"._

![lab-005-scrn-22](images/lab-005-scrn-22.png)
_Gambar 22. http://13.211.171.170 → "This is INSTANCE ip-192-168-200-6…"._

### Step 5 — Target group dan Application Load Balancer

**Target group** `lab-005-tg`: Instances, HTTP:80, VPC lab-005, health check `/`, target web-A + web-B.

![lab-005-scrn-23](images/lab-005-scrn-23.png)
_Gambar 23. Register targets: web-A dan web-B port 80._

![lab-005-scrn-24](images/lab-005-scrn-24.png)
_Gambar 24. Target group dibuat; status Unused karena belum terhubung ke load balancer._

**Load balancer** `lab-005-alb`: Application, internet-facing, IPv4, VPC lab-005 di 2a (subnet-A) + 2b (subnet-B), SG web-sg, listener HTTP:80 → forward `lab-005-tg`.

![lab-005-scrn-25](images/lab-005-scrn-25.png)
_Gambar 25. Pilihan jenis load balancer: Application, Network, Gateway (+ Envoy)._

![lab-005-scrn-26](images/lab-005-scrn-26.png)
_Gambar 26. Basic configuration: lab-005-alb, Internet-facing, IPv4._

![lab-005-scrn-27](images/lab-005-scrn-27.png)
_Gambar 27. Network mapping 2 AZ + security group web-sg._

![lab-005-scrn-28](images/lab-005-scrn-28.png)
_Gambar 28. Listener HTTP:80 → forward ke lab-005-tg (100%)._

![lab-005-scrn-29](images/lab-005-scrn-29.png)
_Gambar 29. ALB dibuat, status Provisioning; DNS lab-005-alb-1211198971.ap-southeast-2.elb.amazonaws.com._

## Pengujian & Validasi

![lab-005-scrn-30](images/lab-005-scrn-30.png)
_Gambar 30. ALB Active._

![lab-005-scrn-31](images/lab-005-scrn-31.png)
_Gambar 31. Target group: 2 Healthy._

![lab-005-scrn-32](images/lab-005-scrn-32.png)
_Gambar 32. DNS ALB → dijawab web-A (ip-192-168-100-91)._

![lab-005-scrn-33](images/lab-005-scrn-33.png)
_Gambar 33. Refresh → dijawab web-B (ip-192-168-200-6)._

![lab-005-scrn-34](images/lab-005-scrn-34.png)
_Gambar 34. Uji failover: web-A di-Stop._

![lab-005-scrn-35](images/lab-005-scrn-35.png)
_Gambar 35. Setelah web-A mati, ALB hanya menjawab dari web-B._

| Uji | Hasil |
| --- | --- |
| Akses langsung web-A / web-B lewat public IP | ✅ masing-masing menampilkan hostname sendiri |
| Target group health check | ✅ 2 Healthy |
| Refresh DNS ALB berulang kali | ✅ jawaban bergantian web-A ⇄ web-B (round robin) |
| Stop web-A lalu akses DNS ALB | ✅ hanya web-B yang menjawab, tanpa error |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Load balancer `lab-005-alb` | Deleted |
| 2 | Target group `lab-005-tg` | Deleted |
| 3 | Instance web-A, web-B | Terminated |
| 4 | Security group `web-sg` | Deleted |
| 5 | Key pair `lab-005` | Deleted |
| 6 | VPC `lab-005` (+ 2 subnet, route table, IGW) | Deleted ("lab-005 and 3 other resources") |

ALB dihapus pertama karena berbayar per jam dan karena network interface-nya mengunci security group & subnet.

![lab-005-scrn-36](images/lab-005-scrn-36.png)
_Gambar 36. Load balancer dihapus._

![lab-005-scrn-37](images/lab-005-scrn-37.png)
_Gambar 37. Target group dihapus._

![lab-005-scrn-38](images/lab-005-scrn-38.png)
_Gambar 38. web-A dan web-B shutting-down._

![lab-005-scrn-39](images/lab-005-scrn-39.png)
_Gambar 39. web-sg dihapus._

![lab-005-scrn-40](images/lab-005-scrn-40.png)
_Gambar 40. Key pair lab-005 dihapus._

![lab-005-scrn-41](images/lab-005-scrn-41.png)
_Gambar 41. VPC lab-005 dihapus; tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Membuka main route table yang salah | Daftar Route tables menampilkan milik default VPC (172.31.0.0/16) dan belum di-refresh | Cancel; buka dari VPC lab-005 → *Main route table* (rtb-014791c23aaa6629d), cek route `192.168.0.0/16 → local` |
| Launch web-B gagal: "security group 'web-sg' already exists" | Memilih *Create security group* dengan nama yang sudah dipakai web-A | Edit instance config → *Select existing security group* → web-sg |
| Panduan memakai Amazon Linux 2 + `yum` | AMI lama | Amazon Linux 2023 + `dnf`, `$(hostname)` |

## Kesimpulan

Application Load Balancer membagi request HTTP ke beberapa server di Availability Zone berbeda dan terus memeriksa kesehatannya. Saat satu server mati, health check menandainya tidak sehat dan ALB otomatis mengalihkan semua request ke server yang masih hidup — pengguna tetap dilayani lewat satu alamat DNS yang sama. Inilah dasar arsitektur web yang *highly available*.
