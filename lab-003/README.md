# Lab-003 — Private Subnet + Bastion Host + NAT Gateway

Tingkat kesulitan: 1 · Tanggal: 8 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Melanjutkan Lab-002: instance di **private subnet** tetap tidak bisa dimasuki dari internet, tetapi sekarang bisa **keluar** ke internet (misalnya untuk update atau download) melalui **NAT Gateway** di public subnet.

## Diagram Arsitektur

![lab-003-arch-01](images/lab-003-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| NAT Gateway | Layanan yang meneruskan koneksi **keluar** dari subnet private ke internet, dan menolak koneksi **masuk** yang tidak diminta | `lab-003` (nat-00a0bc347b6880093), Zonal, Public, di subnet `public` |
| Elastic IP | Public IP statis milik akun; dipakai NAT sebagai alamat keluarnya | 15.134.10.109 |
| Route table `private` | Route table baru untuk subnet private, dengan default route ke NAT | `0.0.0.0/0 → nat-…` |
| Bastion host | Server loncatan di public subnet untuk SSH ke private | `lab-003-bastion` |

Perbedaan IGW dan NAT: **IGW** membuat subnet public bisa keluar-masuk internet (dua arah). **NAT Gateway** hanya mengizinkan subnet private keluar (satu arah). NAT sendiri berada di subnet public dan keluar lewat IGW.

> ⚠️ Biaya: NAT Gateway dan Elastic IP ditagih per jam (dipotong dari credit Free plan), jadi lab dikerjakan dalam satu sesi lalu langsung dihapus.

![lab-003-scrn-01](images/lab-003-scrn-01.png)
_Gambar 1. Console Home sebelum lab: akun 951475424718, region Sydney, credit tersisa $119.99._

## Langkah-langkah

### Step 1 — Ulangi Lab-002 dengan nama `lab-003`

#### 1a. VPC `lab-003` (192.168.0.0/16)

![lab-003-scrn-02](images/lab-003-scrn-02.png)
_Gambar 2. Form Create VPC._

![lab-003-scrn-03](images/lab-003-scrn-03.png)
_Gambar 3. VPC lab-003 (vpc-0eb86e288e484421b) berhasil dibuat._

#### 1b. Internet Gateway `lab-003`

![lab-003-scrn-04](images/lab-003-scrn-04.png)
_Gambar 4. IGW dibuat (Detached)._

![lab-003-scrn-05](images/lab-003-scrn-05.png)
_Gambar 5. IGW igw-03e4bc3acab9379a6 Attached ke VPC lab-003._

#### 1c. Subnet `public` (192.168.100.0/24) + auto-assign public IP

![lab-003-scrn-06](images/lab-003-scrn-06.png)
_Gambar 6. Form subnet public._

![lab-003-scrn-07](images/lab-003-scrn-07.png)
_Gambar 7. Subnet public (subnet-03036806c0b67c7d4) dibuat._

![lab-003-scrn-08](images/lab-003-scrn-08.png)
_Gambar 8. Auto-assign public IPv4 diaktifkan; AZ ap-southeast-2b._

#### 1d. Route table `public` (0.0.0.0/0 → IGW), associate ke subnet public

![lab-003-scrn-09](images/lab-003-scrn-09.png)
_Gambar 9. Routes: 0.0.0.0/0 → igw-03e4bc3acab9379a6 dan 192.168.0.0/16 → local._

![lab-003-scrn-10](images/lab-003-scrn-10.png)
_Gambar 10. Route table public di-associate ke subnet public._

#### 1e. Subnet `private` (192.168.200.0/24), AZ sama dengan public

![lab-003-scrn-11](images/lab-003-scrn-11.png)
_Gambar 11. Form subnet private, AZ ap-southeast-2b (sama dengan NAT nanti)._

![lab-003-scrn-12](images/lab-003-scrn-12.png)
_Gambar 12. Subnet private (subnet-042fdf8d5dcaef676) dibuat._

#### 1f. Instance A — bastion

| Bagian | Nilai |
| --- | --- |
| Name | `lab-003-bastion` |
| AMI / type | Amazon Linux 2023, t3.micro |
| Key pair | `lab-003` (baru, RSA, .pem) |
| Network | VPC lab-003, subnet `public`, public IP **Enable** |
| Security group | `bastion-sg`: SSH 22 dari 0.0.0.0/0 |

![lab-003-scrn-13](images/lab-003-scrn-13.png)
_Gambar 13. Name dan AMI bastion._

![lab-003-scrn-14](images/lab-003-scrn-14.png)
_Gambar 14. Key pair lab-003; VPC lab-003, subnet public, public IP Enable._

![lab-003-scrn-15](images/lab-003-scrn-15.png)
_Gambar 15. Security group bastion-sg: SSH dari 0.0.0.0/0._

![lab-003-scrn-16](images/lab-003-scrn-16.png)
_Gambar 16. Bastion berhasil di-launch (i-02d8c1bcbd269be6e)._

#### 1g. Instance B — private

| Bagian | Nilai |
| --- | --- |
| Name | `lab-003-private` |
| Key pair | `lab-003` |
| Network | VPC lab-003, subnet `private`, public IP **Disable** |
| Security group | `private-sg`: SSH 22 hanya dari 192.168.100.0/24 |

![lab-003-scrn-17](images/lab-003-scrn-17.png)
_Gambar 17. Network settings instance private._

![lab-003-scrn-18](images/lab-003-scrn-18.png)
_Gambar 18. Instance private berhasil di-launch (i-011f6da957b8c7f1c)._

![lab-003-scrn-19](images/lab-003-scrn-19.png)
_Gambar 19. Kedua instance Running; hanya bastion yang punya public IP (54.253.67.220)._

![lab-003-scrn-20](images/lab-003-scrn-20.png)
_Gambar 20. Bastion: public 54.253.67.220, private 192.168.100.250._

![lab-003-scrn-21](images/lab-003-scrn-21.png)
_Gambar 21. Private: tanpa public IP, private 192.168.200.53._

#### 1h. Uji SEBELUM NAT

```powershell
# PowerShell (Run as administrator)
Start-Service ssh-agent
cd $HOME\Downloads
icacls .\lab-003.pem /inheritance:r
icacls .\lab-003.pem /grant:r "$($env:USERNAME):(R)"
ssh-add .\lab-003.pem
ssh -A ec2-user@54.253.67.220
```

```bash
# di bastion
ssh 192.168.200.53
# di private
curl -m 10 www.google.com
```

![lab-003-scrn-22](images/lab-003-scrn-22.png)
_Gambar 22. Sebelum NAT: `curl: (28) Connection timed out after 10001 milliseconds`. Private belum bisa ke internet._

### Step 2 — Membuat NAT Gateway

**VPC → NAT gateways → Create NAT gateway**: Name `lab-003`, Availability mode **Zonal**, Subnet **public**, Connectivity type **Public**, **Allocate Elastic IP**.

![lab-003-scrn-23](images/lab-003-scrn-23.png)
_Gambar 23. Form NAT Gateway; Elastic IP 15.134.10.109 (eipalloc-0e19605a3bae9e0bb) dialokasikan._

![lab-003-scrn-24](images/lab-003-scrn-24.png)
_Gambar 24. NAT Gateway nat-00a0bc347b6880093 Available, private IP 192.168.100.157 di subnet public._

### Step 3 — Route table `private` dengan default route ke NAT

**Route tables → Create route table**: Name `private`, VPC lab-003 → **Edit routes** → `0.0.0.0/0 → NAT Gateway nat-00a0bc347b6880093`.

![lab-003-scrn-25](images/lab-003-scrn-25.png)
_Gambar 25. Routes: 0.0.0.0/0 → nat-00a0bc347b6880093 dan 192.168.0.0/16 → local._

### Step 4 — Associate route table ke subnet private

**Subnet associations → Edit subnet associations** → centang `private`.

![lab-003-scrn-26](images/lab-003-scrn-26.png)
_Gambar 26. Route table private (rtb-064416c3f50093170) di-associate ke subnet private._

## Pengujian & Validasi (SESUDAH NAT)

Dari instance private (masuk lewat bastion):

```bash
curl -I www.google.com               # HTTP/1.1 200 OK
ping -c 3 8.8.8.8                    # 0% packet loss
curl https://checkip.amazonaws.com   # 15.134.10.109 = Elastic IP NAT
```

![lab-003-scrn-27](images/lab-003-scrn-27.png)
_Gambar 27. Sesudah NAT: Google menjawab 200 OK, ping 0% loss, IP keluar = 15.134.10.109 (Elastic IP NAT)._

| Uji dari instance private | Sebelum NAT | Sesudah NAT |
| --- | --- | --- |
| `curl www.google.com` | ❌ Connection timed out | ✅ HTTP/1.1 200 OK |
| `ping 8.8.8.8` | ❌ | ✅ 0% packet loss |
| Public IP saat keluar | — | 15.134.10.109 (milik NAT, bukan milik instance) |
| Public IP instance private | tidak ada | tetap tidak ada → tetap tidak bisa dimasuki dari internet |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 0 | Kunci di laptop (`ssh-add -D`, hapus `lab-003.pem`) | Dihapus |
| 1 | Instance `lab-003-bastion`, `lab-003-private` | Terminated |
| 2 | NAT Gateway `lab-003` | Deleted |
| 3 | Elastic IP 15.134.10.109 | Released |
| 4 | Security group `bastion-sg`, `private-sg` | Deleted |
| 5 | Key pair `lab-003` | Deleted |
| 6 | VPC `lab-003` (+ 2 subnet, 2 route table, IGW) | Deleted ("lab-003 and 5 other resources") |

![lab-003-scrn-28](images/lab-003-scrn-28.png)
_Gambar 28. Keluar dari kedua instance, kunci dihapus dari agent dan laptop._

![lab-003-scrn-29](images/lab-003-scrn-29.png)
_Gambar 29. Kedua instance shutting-down (terminate)._

![lab-003-scrn-30](images/lab-003-scrn-30.png)
_Gambar 30. NAT Gateway sedang Deleting._

![lab-003-scrn-31](images/lab-003-scrn-31.png)
_Gambar 31. Elastic IP belum bisa di-release selama NAT masih Deleting (lihat Kendala)._

![lab-003-scrn-32](images/lab-003-scrn-32.png)
_Gambar 32. bastion-sg dan private-sg dihapus._

![lab-003-scrn-33](images/lab-003-scrn-33.png)
_Gambar 33. Key pair lab-003 dihapus._

![lab-003-scrn-34](images/lab-003-scrn-34.png)
_Gambar 34. NAT Gateway Deleted._

![lab-003-scrn-35](images/lab-003-scrn-35.png)
_Gambar 35. Elastic IP 15.134.10.109 released._

![lab-003-scrn-36](images/lab-003-scrn-36.png)
_Gambar 36. VPC lab-003 dan 5 resource terkait dihapus; tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Elastic IP: *"Cannot be released with association IDs"* | NAT masih berstatus Deleting, jadi IP masih terpasang | Tunggu NAT **Deleted** (1–3 menit), lalu release |
| SSH ke bastion terputus setelah lama diam | Sesi SSH idle | Masuk ulang `ssh -A …`, lalu `ssh <private-ip>` |
| Login Console salah halaman (IAM user sign in) | Akun dibuat sebagai project account AWS dengan login Google | Pilih login **Google** dengan akun Google yang benar |
| Panduan memakai `ssh-add -K` | Opsi khusus macOS | Windows: `Start-Service ssh-agent` (admin), lalu `ssh-add` |

## Kesimpulan

NAT Gateway memberi instance di private subnet akses **keluar** ke internet tanpa memberinya public IP. Kuncinya ada di route table: subnet private diberi route `0.0.0.0/0 → NAT`, sedangkan NAT sendiri berada di subnet public yang route-nya `0.0.0.0/0 → IGW`. Hasilnya, instance private bisa update/download, tetapi tetap tidak bisa dijangkau dari internet. Karena NAT dan Elastic IP berbayar per jam, keduanya harus dihapus/di-release setelah selesai, dengan urutan NAT dulu baru Elastic IP.
