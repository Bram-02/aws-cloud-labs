# Lab-007 — Simple EC2 Auto Scaling + Load Balancing

Tingkat kesulitan: 1 · Tanggal: 10 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Melanjutkan [Lab-006](../lab-006) dengan menambahkan **Application Load Balancer (ALB)** di depan Auto Scaling Group. Pengguna cukup mengakses **satu alamat DNS**, sementara setiap instance yang diluncurkan atau dihapus oleh ASG **otomatis terdaftar/keluar** dari target group ALB. Saat CPU ≥ 75% dan ASG menambah instance ke-2, ALB langsung membagi request ke kedua instance.

## Diagram Arsitektur

![lab-007-arch-01](images/lab-007-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Application Load Balancer | Load balancer layer 7 (HTTP) yang membagi request ke banyak target dan memeriksa kesehatannya | `lab-007-alb`, internet-facing, 2 AZ |
| Target group | Daftar target + health check yang dituju listener ALB | `lab-007-tg`, HTTP:80, path `/` — **dibuat kosong** |
| Integrasi ASG ↔ target group | ASG otomatis *register* instance baru dan *deregister* instance yang dihapus | Edit ASG → Load balancing → `lab-007-tg` |
| Launch template + versi | Cetakan instance; perubahan dibuat sebagai **versi baru**, lalu dijadikan *default* | v1 (tanpa key pair) → **v2** (dengan key pair) |
| Target tracking | Menjaga rata-rata CPU grup di sekitar 75% lewat alarm CloudWatch | AlarmHigh (CPU > 75, 3 menit) / AlarmLow (CPU < 52,5, 15 menit) |
| Round robin | ALB mengirim request bergantian ke target yang Healthy | jawaban bergantian 2a ⇄ 2b |

## Langkah-langkah

### Step 1 — Jaringan (sama seperti Lab-006)

| Resource | Nilai | ID |
| --- | --- | --- |
| VPC | `lab-007`, 192.168.0.0/16 | vpc-0a4144ce67852f473 |
| subnet-A | 192.168.100.0/24, ap-southeast-2a, auto-assign public IP | subnet-0ba9574b205d6b191 |
| subnet-B | 192.168.200.0/24, ap-southeast-2b, auto-assign public IP | subnet-009c50b68a5df6226 |
| Internet Gateway | `lab-007` | igw-0d9f5726906eb378b |
| Main route table | `0.0.0.0/0 → IGW`, associate subnet-A & subnet-B | rtb-0c278cf667641fee5 |

![lab-007-scrn-01](images/lab-007-scrn-01.png)
_Gambar 1. Form Create VPC lab-007._

![lab-007-scrn-02](images/lab-007-scrn-02.png)
_Gambar 2. VPC lab-007 dibuat; main route table rtb-0c278cf667641fee5._

![lab-007-scrn-03](images/lab-007-scrn-03.png)
_Gambar 3. Form subnet-A (2a, 192.168.100.0/24)._

![lab-007-scrn-04](images/lab-007-scrn-04.png)
_Gambar 4. Form subnet-B (2b, 192.168.200.0/24)._

![lab-007-scrn-05](images/lab-007-scrn-05.png)
_Gambar 5. Auto-assign public IPv4 untuk subnet-A._

![lab-007-scrn-06](images/lab-007-scrn-06.png)
_Gambar 6. Auto-assign public IPv4 untuk subnet-B._

![lab-007-scrn-07](images/lab-007-scrn-07.png)
_Gambar 7. IGW lab-007 Attached ke VPC lab-007._

![lab-007-scrn-08](images/lab-007-scrn-08.png)
_Gambar 8. Route 0.0.0.0/0 → igw-0d9f5726906eb378b ditambahkan._

![lab-007-scrn-09](images/lab-007-scrn-09.png)
_Gambar 9. Main route table ter-associate dengan 2 subnet._

### Step 2 — Security group dan key pair

![lab-007-scrn-10](images/lab-007-scrn-10.png)
_Gambar 10. Security group `web-access` (sg-0f2e1afcb8d286b9b): SSH 22 + HTTP 80 dari 0.0.0.0/0. Dipakai oleh instance dan ALB._

![lab-007-scrn-11](images/lab-007-scrn-11.png)
_Gambar 11. Key pair lab-007 dibuat dan terunduh._

### Step 3 — Launch template (v1 → v2)

Pengaturan sama dengan Lab-006: Amazon Linux 2023, t3.micro, SG `web-access`, subnet tidak disertakan, detailed monitoring **Enable**, user data [files/user-data.sh](files/user-data.sh) (`dnf install -y httpd stress-ng`).

![lab-007-scrn-12](images/lab-007-scrn-12.png)
_Gambar 12. Error "An AMI is required for templates that will be used with EC2 Auto Scaling" — AMI belum dipilih (lihat Kendala)._

![lab-007-scrn-13](images/lab-007-scrn-13.png)
_Gambar 13. Launch template lab-007 (lt-0d7da0dc5e5983b30) versi 1 dibuat._

![lab-007-scrn-14](images/lab-007-scrn-14.png)
_Gambar 14. Saat membuat ASG terlihat **Key pair name: –** — versi 1 tersimpan tanpa key pair._

![lab-007-scrn-15](images/lab-007-scrn-15.png)
_Gambar 15. Percobaan pertama ASG: VPC lab-007, subnet-A/B._

![lab-007-scrn-16](images/lab-007-scrn-16.png)
_Gambar 16. Percobaan pertama ASG: tanpa load balancer._

![lab-007-scrn-17](images/lab-007-scrn-17.png)
_Gambar 17. Percobaan pertama ASG: 1/1/2, target tracking CPU 75._

![lab-007-scrn-18](images/lab-007-scrn-18.png)
_Gambar 18. Percobaan pertama ASG: additional settings. Wizard ini dibatalkan karena key pair kosong dan sesi console kedaluwarsa._

![lab-007-scrn-19](images/lab-007-scrn-19.png)
_Gambar 19. Modify template (Create new version): versi 2 "v2 - tambah key pair" dibuat._

![lab-007-scrn-20](images/lab-007-scrn-20.png)
_Gambar 20. Set default version → 2._

### Step 4 — Auto Scaling Group (tanpa load balancer dulu)

| Step wizard | Pengaturan |
| --- | --- |
| 1 | Nama `lab-007`, template `lab-007` **Default (2)** — key pair lab-007 |
| 2 | VPC lab-007, subnet-A (2a) + subnet-B (2b), Balanced best effort |
| 3 | **No load balancer** (disambungkan belakangan, sesuai panduan) |
| 4 | Desired 1 · Min 1 · Max 2 · Target tracking Average CPU 75, warmup 300 · group metrics aktif |
| 6 | Tag `Name = lab-007-asg` |

![lab-007-scrn-21](images/lab-007-scrn-21.png)
_Gambar 21. Step 1: launch template Default (2), Key pair name: lab-007._

![lab-007-scrn-22](images/lab-007-scrn-22.png)
_Gambar 22. Step 2: subnet belum dipilih._

![lab-007-scrn-23](images/lab-007-scrn-23.png)
_Gambar 23. Step 2: subnet-A dan subnet-B dipilih._

![lab-007-scrn-24](images/lab-007-scrn-24.png)
_Gambar 24. Step 4: masih "No scaling policies" — diperbaiki._

![lab-007-scrn-25](images/lab-007-scrn-25.png)
_Gambar 25. Step 4: Target tracking scaling policy, Average CPU utilization 75, warmup 300._

![lab-007-scrn-26](images/lab-007-scrn-26.png)
_Gambar 26. Step 4: Enable group metrics collection within CloudWatch._

![lab-007-scrn-27](images/lab-007-scrn-27.png)
_Gambar 27. Step 6: tag Name = lab-007-asg._

![lab-007-scrn-28](images/lab-007-scrn-28.png)
_Gambar 28. Review: launch template v2, subnet-A/B._

![lab-007-scrn-29](images/lab-007-scrn-29.png)
_Gambar 29. Review: load balancer –, health check EC2, ukuran grup._

![lab-007-scrn-30](images/lab-007-scrn-30.png)
_Gambar 30. Review: target tracking CPU 75, monitoring Enabled._

![lab-007-scrn-31](images/lab-007-scrn-31.png)
_Gambar 31. Review: tag dan tombol Create Auto Scaling group._

![lab-007-scrn-32](images/lab-007-scrn-32.png)
_Gambar 32. ASG lab-007 dibuat tanpa error (service-linked role sudah ada sejak Lab-006)._

### Step 5 — Target group kosong + Application Load Balancer

![lab-007-scrn-33](images/lab-007-scrn-33.png)
_Gambar 33. Target group `lab-007-tg`: Instances, HTTP:80, VPC lab-007._

![lab-007-scrn-34](images/lab-007-scrn-34.png)
_Gambar 34. Register targets: instance ASG sudah terlihat Running, tetapi sengaja **tidak dipilih** (0 selected)._

![lab-007-scrn-35](images/lab-007-scrn-35.png)
_Gambar 35. lab-007-tg: Total targets 0, Load balancer: None associated._

![lab-007-scrn-36](images/lab-007-scrn-36.png)
_Gambar 36. ALB network mapping: VPC lab-007, subnet-A (2a) dan subnet-B (2b)._

![lab-007-scrn-37](images/lab-007-scrn-37.png)
_Gambar 37. ALB security group: web-access._

![lab-007-scrn-38](images/lab-007-scrn-38.png)
_Gambar 38. Listener HTTP:80 → forward ke lab-007-tg._

![lab-007-scrn-39](images/lab-007-scrn-39.png)
_Gambar 39. lab-007-alb dibuat (Provisioning); DNS lab-007-alb-1091509740.ap-southeast-2.elb.amazonaws.com._

![lab-007-scrn-40](images/lab-007-scrn-40.png)
_Gambar 40. Sebelum ASG disambungkan: DNS ALB → **503 Service Temporarily Unavailable** (target group kosong)._

### Step 6 — Edit ASG: sambungkan ke target group (inti Lab-007)

ASG lab-007 → tab **Integrations** → Load balancing → **Edit** → centang *Application, Network or Gateway Load Balancer target groups* → `lab-007-tg` → **Update**.

![lab-007-scrn-41](images/lab-007-scrn-41.png)
_Gambar 41. Edit lab-007: target group lab-007-tg (Application Load Balancer lab-007-alb)._

![lab-007-scrn-42](images/lab-007-scrn-42.png)
_Gambar 42. Auto Scaling group updated successfully; load balancer target groups: lab-007-tg._

![lab-007-scrn-43](images/lab-007-scrn-43.png)
_Gambar 43. Tanpa Register manual, lab-007-tg kini berisi 1 target i-0273c07c2b3b97280 **Healthy**; Load balancer: lab-007-alb._

![lab-007-scrn-44](images/lab-007-scrn-44.png)
_Gambar 44. DNS ALB kini menjawab "This is INSTANCE ip-192-168-100-147"._

## Pengujian & Validasi

### Stress test → scale-out → load balancing

```bash
ssh -i .\lab-007.pem ec2-user@16.176.156.112
stress-ng --cpu 0 --timeout 15m &
top
```

![lab-007-scrn-45](images/lab-007-scrn-45.png)
_Gambar 45. Instance lab-007-asg: public IP 16.176.156.112, private 192.168.100.147, subnet-A, ASG lab-007._

![lab-007-scrn-46](images/lab-007-scrn-46.png)
_Gambar 46. SSH + stress-ng dijalankan; top: %Cpu 100 us._

![lab-007-scrn-47](images/lab-007-scrn-47.png)
_Gambar 47. Dua proses stress-ng-cpu 100%; httpd tetap berjalan._

![lab-007-scrn-48](images/lab-007-scrn-48.png)
_Gambar 48. Alarm sebelum ambang tercapai: AlarmHigh OK, AlarmLow berubah ke OK (13:49 UTC) karena CPU naik._

![lab-007-scrn-49](images/lab-007-scrn-49.png)
_Gambar 49. AlarmHigh **In alarm** 13:51:55 UTC (20:51 WIB) — CPUUtilization > 75 for 3 datapoints within 3 minutes._

![lab-007-scrn-50](images/lab-007-scrn-50.png)
_Gambar 50. Activity history: (1) launch awal 19:55, (2) "Updating load balancers/target groups: Added … lab-007-tg" 20:43, (3) launch i-0e134c8762f32c064 karena AlarmHigh, desired 1 → 2 (20:52)._

![lab-007-scrn-51](images/lab-007-scrn-51.png)
_Gambar 51. Target group otomatis berisi 2 target Healthy: i-0e134c8762f32c064 dan i-0273c07c2b3b97280._

![lab-007-scrn-52](images/lab-007-scrn-52.png)
_Gambar 52. DNS ALB → ip-192-168-100-147 (instance awal, 2a)._

![lab-007-scrn-53](images/lab-007-scrn-53.png)
_Gambar 53. Refresh DNS ALB → ip-192-168-200-99 (instance hasil scale-out, 2b)._

### Ringkasan

| Waktu (WIB) | Kejadian |
| --- | --- |
| 19:55 | ASG dibuat → instance 1 (2a) diluncurkan |
| 20:38 | ALB dibuat; target group kosong → DNS memberi **503** |
| 20:43 | ASG di-edit → target group ditambahkan; instance 1 otomatis terdaftar & Healthy → DNS menjawab |
| 20:47 | `stress-ng` dijalankan, CPU 100% |
| 20:51 | AlarmHigh In alarm |
| 20:52 | Instance 2 (2b) diluncurkan (desired 1 → 2) dan otomatis terdaftar di lab-007-tg |
| 20:58 | DNS ALB menjawab bergantian dari 2a dan 2b |

| Uji | Hasil |
| --- | --- |
| ALB dengan target group kosong | ✅ 503 Service Temporarily Unavailable |
| ASG disambungkan ke target group | ✅ instance otomatis ter-register, Healthy |
| CPU ≥ 75% memicu scale-out | ✅ AlarmHigh → desired 1 → 2 |
| Instance baru ikut di belakang ALB | ✅ 2 target Healthy tanpa register manual |
| Load balancing | ✅ refresh DNS → jawaban bergantian 2a ⇄ 2b |

Scale-in (2 → 1) sudah dibuktikan di Lab-006, sehingga di lab ini tidak ditunggu untuk menghemat biaya ALB.

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Load balancer `lab-007-alb` | Deleted (dihapus pertama karena berbayar per jam) |
| 2 | Auto Scaling group `lab-007` | Deleted → kedua instance di-terminate, alarm ikut terhapus |
| 3 | Instance lab-007-asg ×2 | Terminated |
| 4 | Target group `lab-007-tg` | Deleted |
| 5 | Launch template `lab-007` (v1 & v2) | Deleted |
| 6 | CloudWatch alarms | 0 |
| 7 | Key pair `lab-007` + file `.pem` lokal | Deleted |
| 8 | Security group `web-access` | Deleted |
| 9 | VPC `lab-007` (+ subnet, route table, IGW) | Deleted ("lab-007 and 3 other resources") |

![lab-007-scrn-54](images/lab-007-scrn-54.png)
_Gambar 54. Load balancer lab-007-alb dihapus._

![lab-007-scrn-55](images/lab-007-scrn-55.png)
_Gambar 55. ASG lab-007 Deleting._

![lab-007-scrn-56](images/lab-007-scrn-56.png)
_Gambar 56. Kedua instance Terminated._

![lab-007-scrn-57](images/lab-007-scrn-57.png)
_Gambar 57. Target group lab-007-tg dihapus._

![lab-007-scrn-58](images/lab-007-scrn-58.png)
_Gambar 58. Launch template dihapus._

![lab-007-scrn-59](images/lab-007-scrn-59.png)
_Gambar 59. CloudWatch Alarms (0)._

![lab-007-scrn-60](images/lab-007-scrn-60.png)
_Gambar 60. Key pair lab-007 dihapus._

![lab-007-scrn-61](images/lab-007-scrn-61.png)
_Gambar 61. File lab-007.pem lokal dihapus._

![lab-007-scrn-62](images/lab-007-scrn-62.png)
_Gambar 62. Security group web-access dihapus._

![lab-007-scrn-63](images/lab-007-scrn-63.png)
_Gambar 63. VPC lab-007 dihapus; tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| "An AMI is required for templates that will be used with EC2 Auto Scaling" | AMI belum dipilih; opsi *Auto Scaling guidance* memeriksa isian wajib | Pilih Quick Start → Amazon Linux 2023 |
| Launch template v1 tersimpan tanpa key pair (Key pair name: –) | Key pair tertinggal di *Don't include* saat memperbaiki error AMI | *Modify template (Create new version)* → v2 dengan key pair lab-007 → *Set default version* = 2 |
| Wizard ASG menampilkan "error occurred, please reload" | Halaman wizard terbuka ±6 jam, sesi console kedaluwarsa | Reload, login ulang (Google + MFA), ulangi wizard |
| Step 4 kembali ke "No scaling policies" saat wizard diulang | Isian wizard tidak tersimpan | Pilih ulang Target tracking CPU 75 dan centang group metrics |
| `ssh … ec2-user@<public-ip>` → "hostname contains invalid characters" | `<public-ip>` hanya placeholder | Ganti dengan IP sebenarnya (16.176.156.112) |

## Kesimpulan

Dengan menyambungkan Auto Scaling Group ke target group Application Load Balancer, instance yang dibuat ASG otomatis didaftarkan ke ALB dan diperiksa kesehatannya, tanpa langkah *Register targets* manual. Ketika beban CPU melewati 75%, ASG menambah instance di Availability Zone lain dan ALB langsung membagi request ke kedua instance secara bergantian. Pengguna hanya mengenal satu alamat DNS, sementara jumlah server di belakangnya naik-turun mengikuti beban — inilah pola dasar aplikasi web yang **elastis** dan **highly available** di AWS.
