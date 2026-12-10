# Lab-006 — Simple EC2 Auto Scaling

Tingkat kesulitan: 1 · Tanggal: 10 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Membuat **Auto Scaling Group (ASG)** yang awalnya hanya menjalankan **1 instance EC2**. Sebuah aturan (*scaling policy*) dipasang supaya ASG **otomatis meluncurkan instance ke-2** ketika rata-rata CPU mencapai **75%**, lalu **mengurangi kembali** ke 1 instance saat beban turun.

## Diagram Arsitektur

![lab-006-arch-01](images/lab-006-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| EC2 Auto Scaling | Layanan yang otomatis menambah/mengurangi instance EC2 berdasarkan kondisi tertentu | ASG `lab-006` |
| Launch Template | "Cetakan" instance: AMI, tipe, key pair, security group, user data. Pengganti **Launch Configuration** (sudah deprecated & tidak tersedia untuk akun baru sejak 2023) | `lab-006` (lt-0753a4963e59fc0de) |
| Auto Scaling Group | Kelompok logis instance yang dikelola ASG, dengan batas **min / desired / max** | min 1 · desired 1 · max 2, di subnet-A (2a) & subnet-B (2b) |
| Target tracking policy | Policy yang menjaga suatu metrik di sekitar nilai target; AWS otomatis membuat alarm CloudWatch-nya | Average CPU utilization = **75** |
| CloudWatch alarm | Pemicu aksi saat metrik melewati ambang | AlarmHigh: CPU > 75 (3 menit) · AlarmLow: CPU < 52,5 (15 menit) |
| Detailed monitoring | Metrik EC2 dikirim tiap **1 menit** (default 5 menit) → scaling lebih cepat | Enable di launch template |
| Instance warmup | Waktu tunggu sebelum metrik instance baru ikut dihitung rata-rata grup | 300 detik |
| Service-linked role | Role IAM khusus yang dibuat otomatis agar Auto Scaling boleh mengelola EC2/CloudWatch | `AWSServiceRoleForAutoScaling` |
| stress-ng | Tool untuk membebani CPU secara sengaja | `stress-ng --cpu 0 --timeout 15m` |

## Langkah-langkah

Sesuai panduan, lab ini diawali dengan langkah 1–3 Lab-005 (VPC, dua subnet public, IGW, route table) dengan nama `lab-006`.

### Step 1 — VPC dan dua subnet public

| Resource | Nilai | ID |
| --- | --- | --- |
| VPC | `lab-006`, 192.168.0.0/16 | vpc-06ce2697172d17854 |
| subnet-A | 192.168.100.0/24, ap-southeast-2a, auto-assign public IP | subnet-04b2929fd6d4f1e7a |
| subnet-B | 192.168.200.0/24, ap-southeast-2b, auto-assign public IP | subnet-038868ad375872974 |
| Internet Gateway | `lab-006`, attached | igw-0595406a22acd9395 |
| Main route table | `0.0.0.0/0 → IGW`, associate subnet-A & subnet-B | rtb-0a56db9855b908a69 |

![lab-006-scrn-01](images/lab-006-scrn-01.png)
_Gambar 1. Form Create VPC lab-006 (192.168.0.0/16)._

![lab-006-scrn-02](images/lab-006-scrn-02.png)
_Gambar 2. VPC lab-006 berhasil dibuat._

![lab-006-scrn-03](images/lab-006-scrn-03.png)
_Gambar 3. Form subnet-A (ap-southeast-2a, 192.168.100.0/24)._

![lab-006-scrn-04](images/lab-006-scrn-04.png)
_Gambar 4. Form subnet-B (ap-southeast-2b, 192.168.200.0/24)._

![lab-006-scrn-05](images/lab-006-scrn-05.png)
_Gambar 5. subnet-A dan subnet-B berhasil dibuat._

![lab-006-scrn-06](images/lab-006-scrn-06.png)
_Gambar 6. Auto-assign public IPv4 diaktifkan untuk subnet-A._

### Step 2 — Internet Gateway

![lab-006-scrn-07](images/lab-006-scrn-07.png)
_Gambar 7. IGW lab-006 (igw-0595406a22acd9395) Attached ke VPC lab-006._

![lab-006-scrn-08](images/lab-006-scrn-08.png)
_Gambar 8. Auto-assign public IPv4 diaktifkan untuk subnet-B._

### Step 3 — Main route table

![lab-006-scrn-09](images/lab-006-scrn-09.png)
_Gambar 9. Main route table rtb-0a56db9855b908a69 sebelum diubah: hanya 192.168.0.0/16 → local._

![lab-006-scrn-10](images/lab-006-scrn-10.png)
_Gambar 10. Route 0.0.0.0/0 → igw-0595406a22acd9395 ditambahkan (2 route Active)._

![lab-006-scrn-11](images/lab-006-scrn-11.png)
_Gambar 11. Subnet associations berhasil diperbarui._

![lab-006-scrn-12](images/lab-006-scrn-12.png)
_Gambar 12. Explicit subnet associations: subnet-A dan subnet-B._

### Step 4 — Security group dan key pair

![lab-006-scrn-13](images/lab-006-scrn-13.png)
_Gambar 13. Security group `web-access` (sg-0a74634aff8127ed1) di VPC lab-006: inbound SSH 22 dan HTTP 80 dari 0.0.0.0/0._

![lab-006-scrn-14](images/lab-006-scrn-14.png)
_Gambar 14. Key pair `lab-006` (RSA, .pem) dibuat dan terunduh._

### Step 5 — Launch Template (pengganti Launch Configuration)

Panduan asli memakai **Launch Configuration**. Sejak 2023 akun AWS baru hanya bisa membuat ASG dari **Launch Template** (lihat info di Gambar 21), jadi langkah ini diganti dengan launch template berisi pengaturan yang sama.

| Pengaturan | Nilai |
| --- | --- |
| Nama | `lab-006` + centang *Auto Scaling guidance* |
| AMI | Amazon Linux 2023 (ami-052592480e545694f) |
| Instance type | t3.micro (2 vCPU, 1 GiB) |
| Key pair | `lab-006` |
| Subnet | *Don't include* (dipilih di ASG) |
| Security group | `web-access` |
| Detailed CloudWatch monitoring | **Enable** |
| User data | [files/user-data.sh](files/user-data.sh) |

User data versi Amazon Linux 2023 (panduan asli memakai `yum`, `amazon-linux-extras`, `epel`, dan `stress` yang hanya ada di Amazon Linux 2):

```bash
#!/bin/bash
dnf install -y httpd stress-ng
systemctl enable --now httpd
echo "This is INSTANCE $(hostname)" > /var/www/html/index.html
```

![lab-006-scrn-15](images/lab-006-scrn-15.png)
_Gambar 15. Nama template lab-006, centang Auto Scaling guidance, Quick Start Amazon Linux._

![lab-006-scrn-16](images/lab-006-scrn-16.png)
_Gambar 16. AMI Amazon Linux 2023, t3.micro, key pair lab-006, subnet tidak disertakan._

![lab-006-scrn-17](images/lab-006-scrn-17.png)
_Gambar 17. Security group web-access dipilih._

![lab-006-scrn-18](images/lab-006-scrn-18.png)
_Gambar 18. Detailed CloudWatch monitoring: Enable._

![lab-006-scrn-19](images/lab-006-scrn-19.png)
_Gambar 19. User data: dnf install httpd stress-ng._

![lab-006-scrn-20](images/lab-006-scrn-20.png)
_Gambar 20. Launch template lab-006 (lt-0753a4963e59fc0de) berhasil dibuat._

### Step 6 — Auto Scaling Group

| Step wizard | Pengaturan |
| --- | --- |
| 1. Launch template | Nama ASG `lab-006`, template `lab-006` versi Default |
| 2. Launch options | VPC lab-006, subnet-A (2a) + subnet-B (2b), *Balanced best effort* |
| 3. Integrasi | No load balancer, no VPC Lattice, EC2 health check, grace period 300 s |
| 4. Ukuran & scaling | Desired 1, Min 1, Max 2 · Target tracking *Average CPU utilization* = 75, warmup 300 s · group metrics collection aktif |
| 5. Notifications | — (tidak dipakai) |
| 6. Tags | `Name = lab-006-asg` (tag new instances) |

![lab-006-scrn-21](images/lab-006-scrn-21.png)
_Gambar 21. Step 1: nama ASG dan launch template lab-006. Info biru menjelaskan Launch Configuration tidak tersedia untuk akun baru._

![lab-006-scrn-22](images/lab-006-scrn-22.png)
_Gambar 22. Step 2: VPC lab-006 dengan subnet-A dan subnet-B._

![lab-006-scrn-23](images/lab-006-scrn-23.png)
_Gambar 23. Step 3: tanpa load balancer, health check EC2._

![lab-006-scrn-24](images/lab-006-scrn-24.png)
_Gambar 24. Step 4: desired 1, min 1, max 2, target tracking Average CPU utilization 75._

![lab-006-scrn-25](images/lab-006-scrn-25.png)
_Gambar 25. Step 4: instance maintenance No policy, Enable group metrics collection within CloudWatch._

![lab-006-scrn-26](images/lab-006-scrn-26.png)
_Gambar 26. Step 6: tag Name = lab-006-asg._

![lab-006-scrn-27](images/lab-006-scrn-27.png)
_Gambar 27. Step 7: review._

![lab-006-scrn-28](images/lab-006-scrn-28.png)
_Gambar 28. ASG dibuat, tetapi scaling policy gagal karena service-linked role belum aktif (lihat Kendala)._

![lab-006-scrn-29](images/lab-006-scrn-29.png)
_Gambar 29. Scaling policy dibuat ulang manual: Target Tracking Policy, Average CPU utilization 75, Enabled._

![lab-006-scrn-30](images/lab-006-scrn-30.png)
_Gambar 30. Activity history masih kosong beberapa menit karena role belum siap._

![lab-006-scrn-31](images/lab-006-scrn-31.png)
_Gambar 31. ASG meluncurkan instance pertama i-0a4c301d62fa19c6a (desired 0 → 1), status At desired capacity._

![lab-006-scrn-32](images/lab-006-scrn-32.png)
_Gambar 32. Instance lab-006-asg Running, 3/3 checks passed, monitoring enabled._

![lab-006-scrn-33](images/lab-006-scrn-33.png)
_Gambar 33. Detail instance: public IP 3.107.72.238, private IP 192.168.100.176, subnet-A, Auto Scaling group lab-006._

## Pengujian & Validasi

### Uji 1 — Web server dari launch template

![lab-006-scrn-34](images/lab-006-scrn-34.png)
_Gambar 34. http://3.107.72.238 → "This is INSTANCE ip-192-168-100-176…"._

![lab-006-scrn-35](images/lab-006-scrn-35.png)
_Gambar 35. SSH ke instance: stress-ng 0.15.05 terpasang, nproc = 2._

### Uji 2 — Stress CPU → scale-out

```bash
stress-ng --cpu 0 --timeout 15m &   # bebani semua vCPU selama 15 menit
top
```

![lab-006-scrn-36](images/lab-006-scrn-36.png)
_Gambar 36. top: %Cpu(s) 100 us, dua proses stress-ng-cpu masing-masing 100%._

![lab-006-scrn-37](images/lab-006-scrn-37.png)
_Gambar 37. Grafik CPU periode 5 menit — kenaikan belum terlihat jelas (baru ~25%)._

![lab-006-scrn-38](images/lab-006-scrn-38.png)
_Gambar 38. Grafik CPU periode 1 menit (detailed monitoring): lonjakan kecil saat boot (user data), lalu 100% mulai 01:29 UTC._

![lab-006-scrn-39](images/lab-006-scrn-39.png)
_Gambar 39. AlarmHigh In alarm (CPUUtilization > 75 for 3 datapoints within 3 minutes); AlarmLow OK._

![lab-006-scrn-40](images/lab-006-scrn-40.png)
_Gambar 40. ASG: Instances 2, 2/2 Healthy, desired capacity 2._

![lab-006-scrn-41](images/lab-006-scrn-41.png)
_Gambar 41. Activity: "monitor alarm TargetTracking-lab-006-AlarmHigh … changing the desired capacity from 1 to 2" → instance i-0677767844a418fb1._

![lab-006-scrn-42](images/lab-006-scrn-42.png)
_Gambar 42. Dua instance lab-006-asg: ap-southeast-2a dan ap-southeast-2b._

![lab-006-scrn-43](images/lab-006-scrn-43.png)
_Gambar 43. Instance ke-2 (16.178.181.218) melayani web dengan hostname ip-192-168-200-129 (subnet-B)._

### Uji 3 — Beban turun → scale-in

![lab-006-scrn-44](images/lab-006-scrn-44.png)
_Gambar 44. AlarmLow In alarm (CPUUtilization < 52.5 for 15 datapoints within 15 minutes); AlarmHigh kembali OK._

![lab-006-scrn-45](images/lab-006-scrn-45.png)
_Gambar 45. Activity: "monitor alarm TargetTracking-lab-006-AlarmLow … changing the desired capacity from 2 to 1" → terminate i-0677767844a418fb1._

![lab-006-scrn-46](images/lab-006-scrn-46.png)
_Gambar 46. Setelah scale-in: i-0a4c… Running, i-0677… Terminated._

### Ringkasan

| Waktu (WIB) | Kejadian | Pemicu | Desired |
| --- | --- | --- | --- |
| 08:19 | ASG dibuat | user | 0 → 1 |
| 08:22 | Instance 1 (2a) Running | selisih desired vs aktual | 1 |
| 08:29 | `stress-ng` dijalankan, CPU 100% | — | 1 |
| 08:32 | AlarmHigh In alarm → instance 2 (2b) diluncurkan | CPU > 75% selama 3 menit | **1 → 2** |
| 08:39 | AlarmHigh kembali OK | rata-rata grup ≈ 50% | 2 |
| 08:53 | AlarmLow In alarm | CPU < 52,5% selama 15 menit | 2 |
| 08:59 | Instance 2 di-terminate | AlarmLow | **2 → 1** |

| Uji | Hasil |
| --- | --- |
| ASG meluncurkan instance pertama secara otomatis | ✅ desired 0 → 1, At desired capacity |
| Web server dari user data | ✅ kedua instance menampilkan hostname masing-masing |
| CPU ≥ 75% memicu scale-out | ✅ AlarmHigh → desired 1 → 2, instance baru di AZ lain |
| CPU turun memicu scale-in | ✅ AlarmLow → desired 2 → 1 |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Auto Scaling group `lab-006` | Deleted (otomatis men-terminate instance & menghapus scaling policy) |
| 2 | Instance lab-006-asg (2 buah) | Terminated |
| 3 | Launch template `lab-006` | Deleted |
| 4 | CloudWatch alarm TargetTracking (2 buah) | Ikut terhapus bersama ASG (Alarms 0) |
| 5 | Key pair `lab-006` (+ file `.pem` lokal) | Deleted |
| 6 | Security group `web-access` | Deleted |
| 7 | VPC `lab-006` (+ 2 subnet, route table, IGW) | Deleted ("lab-006 and 3 other resources") |

ASG dihapus **pertama**: kalau instance di-terminate manual, ASG akan langsung menggantinya karena min = 1. Role `AWSServiceRoleForAutoScaling` dibiarkan (gratis, dipakai lab berikutnya).

![lab-006-scrn-47](images/lab-006-scrn-47.png)
_Gambar 47. ASG lab-006 berstatus Deleting (desired/min/max menjadi 0)._

![lab-006-scrn-48](images/lab-006-scrn-48.png)
_Gambar 48. ASG sudah tidak ada (halaman awal Auto Scaling)._

![lab-006-scrn-49](images/lab-006-scrn-49.png)
_Gambar 49. Kedua instance Terminated._

![lab-006-scrn-50](images/lab-006-scrn-50.png)
_Gambar 50. Launch template dihapus._

![lab-006-scrn-51](images/lab-006-scrn-51.png)
_Gambar 51. CloudWatch Alarms (0)._

![lab-006-scrn-52](images/lab-006-scrn-52.png)
_Gambar 52. Key pair lab-006 dihapus._

![lab-006-scrn-53](images/lab-006-scrn-53.png)
_Gambar 53. Security group web-access dihapus._

![lab-006-scrn-54](images/lab-006-scrn-54.png)
_Gambar 54. VPC lab-006 dihapus; tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Launch Configuration tidak tersedia | Akun dibuat setelah 31 Mei 2023; fitur sudah deprecated | Memakai **Launch Template** dengan pengaturan yang sama |
| User data panduan gagal di AMI baru | `yum`, `amazon-linux-extras`, EPEL, `stress` khusus Amazon Linux 2 | Amazon Linux 2023 + `dnf install httpd stress-ng` |
| "Failed to create 1 Scaling policy … service-linked role isn't available yet" | Pertama kali memakai Auto Scaling; role `AWSServiceRoleForAutoScaling` baru dibuat dan butuh waktu propagasi | Tunggu ±2 menit → ASG → Automatic scaling → *Create dynamic scaling policy* (target tracking CPU 75) |
| Activity history kosong beberapa menit setelah ASG dibuat | Efek yang sama (role belum aktif) | Ditunggu; ASG mencoba lagi otomatis dan instance pertama Successful |
| Notification 1 meminta SNS topic (error merah) | Kotak notifikasi tidak sengaja ditambahkan | *Remove*, lalu Next |
| Grafik CPU tampak hanya ~25% | Periode grafik 5 menit (rata-rata) | Ubah ke **1 minute** (tersedia karena detailed monitoring) |
| `Remove-Item lab-006.pem` → Access denied | File dikunci *read-only* dengan `icacls /grant:r (R)` | `icacls .\lab-006.pem /grant:r "$($env:USERNAME):(F)"` lalu hapus |

## Kesimpulan

EC2 Auto Scaling menjaga jumlah instance sesuai kebutuhan secara otomatis. Launch template menjadi "cetakan" sehingga setiap instance baru langsung siap melayani web tanpa konfigurasi manual. Dengan **target tracking** CPU 75%, AWS membuat dua alarm CloudWatch: **AlarmHigh** yang bereaksi cepat (3 menit) untuk menambah instance, dan **AlarmLow** yang sengaja lambat (15 menit, ambang 52,5%) untuk mengurangi instance — prinsip *scale out fast, scale in slow* agar tidak terjadi naik-turun berulang. Instance tambahan ditempatkan di Availability Zone lain sehingga aplikasi lebih tahan gangguan, dan biaya hanya bertambah selama beban memang tinggi.
