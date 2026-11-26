# Lab-002 — EC2 di Private Subnet + Bastion Host

Tingkat kesulitan: 2 · Tanggal: 26 November 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Membuat VPC sendiri berisi **public subnet** dan **private subnet**, lalu mengakses EC2 di private subnet (tanpa public IP) melalui **bastion host** di public subnet.

## Diagram Arsitektur

![lab-002-arch-01](images/lab-002-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| VPC | Jaringan privat milik sendiri di AWS | `lab-002`, 192.168.0.0/16 |
| Internet Gateway (IGW) | "Pintu" VPC ke internet | `lab-002`, di-attach ke VPC |
| Public subnet | Subnet yang route table-nya punya jalur `0.0.0.0/0 → IGW` | `public` 192.168.100.0/24 |
| Private subnet | Subnet tanpa jalur ke IGW (memakai main route table yang hanya punya `local`) | `private` 192.168.200.0/24 |
| Route table | Tabel yang menentukan ke mana paket dikirim | `public`: `0.0.0.0/0 → igw` + `local` |
| Bastion host | Server "loncatan" di public subnet untuk masuk ke server private | `lab-002-bastion` |
| Agent forwarding (`ssh -A`) | Bastion meminjam kunci dari ssh-agent di laptop, sehingga file `.pem` tidak perlu disalin ke bastion | dipakai saat SSH ke private |

## Langkah-langkah

### 1. Membuat VPC

**VPC → Your VPCs → Create VPC** → *VPC only*, Name `lab-002`, IPv4 CIDR `192.168.0.0/16`.

![lab-002-scrn-01](images/lab-002-scrn-01.png)
_Gambar 1. Form Create VPC._

![lab-002-scrn-02](images/lab-002-scrn-02.png)
_Gambar 2. VPC `lab-002` (vpc-0476305ea99c32130) berhasil dibuat._

### 2. Membuat dan memasang Internet Gateway

**Internet gateways → Create** → Name `lab-002` → **Actions → Attach to VPC** → `lab-002`.

![lab-002-scrn-03](images/lab-002-scrn-03.png)
_Gambar 3. IGW dibuat, status awal Detached._

![lab-002-scrn-04](images/lab-002-scrn-04.png)
_Gambar 4. IGW sudah Attached ke VPC `lab-002`._

### 3. Membuat public subnet

**Subnets → Create subnet** → VPC `lab-002`, Name `public`, CIDR `192.168.100.0/24`. Lalu **Actions → Edit subnet settings → Enable auto-assign public IPv4 address**.

![lab-002-scrn-05](images/lab-002-scrn-05.png)
_Gambar 5. Form subnet `public`._

![lab-002-scrn-06](images/lab-002-scrn-06.png)
_Gambar 6. Subnet `public` berhasil dibuat._

![lab-002-scrn-07](images/lab-002-scrn-07.png)
_Gambar 7. Auto-assign public IPv4 diaktifkan, sehingga instance di subnet ini otomatis mendapat public IP._

### 4. Membuat route table `public`

**Route tables → Create** → Name `public`, VPC `lab-002` → **Edit routes → Add route** `0.0.0.0/0 → Internet Gateway lab-002` → **Subnet associations → Edit** → centang `public`.

![lab-002-scrn-08](images/lab-002-scrn-08.png)
_Gambar 8. Routes: `192.168.0.0/16 → local` dan `0.0.0.0/0 → igw-001f3eaccf36cbee4`._

![lab-002-scrn-09](images/lab-002-scrn-09.png)
_Gambar 9. Route table `public` di-associate ke subnet `public`._

### 5. Membuat private subnet

**Subnets → Create subnet** → VPC `lab-002`, Name `private`, CIDR `192.168.200.0/24`. Tidak perlu route table baru: subnet ini otomatis memakai **main route table** yang hanya berisi route `local`, sehingga tidak bisa ke internet.

![lab-002-scrn-10](images/lab-002-scrn-10.png)
_Gambar 10. Subnet `private` berhasil dibuat._

### 6. Launch instance A — bastion (public subnet)

| Bagian | Nilai |
| --- | --- |
| Name | `lab-002-bastion` |
| AMI / type | Amazon Linux 2023, t3.micro |
| Key pair | Create new → `lab-002` (RSA, .pem) |
| Network | VPC `lab-002`, subnet `public`, Auto-assign public IP **Enable** |
| Security group | `bastion-sg`: SSH TCP 22 dari `0.0.0.0/0` |

![lab-002-scrn-11](images/lab-002-scrn-11.png)
_Gambar 11. Halaman Instances sebelum launch (hanya `lab-001` yang sudah terminated)._

![lab-002-scrn-12](images/lab-002-scrn-12.png)
_Gambar 12. Name dan AMI bastion._

![lab-002-scrn-13](images/lab-002-scrn-13.png)
_Gambar 13. Membuat key pair `lab-002`._

![lab-002-scrn-14](images/lab-002-scrn-14.png)
_Gambar 14. Instance type t3.micro dan key pair `lab-002`._

![lab-002-scrn-15](images/lab-002-scrn-15.png)
_Gambar 15. Network settings bastion: subnet `public`, public IP Enable, `bastion-sg`._

![lab-002-scrn-16](images/lab-002-scrn-16.png)
_Gambar 16. Bastion berhasil di-launch (i-01c52ffcf94288c36)._

### 7. Launch instance B — private (private subnet)

| Bagian | Nilai |
| --- | --- |
| Name | `lab-002-private` |
| AMI / type | Amazon Linux 2023, t3.micro |
| Key pair | `lab-002` (yang sama) |
| Network | VPC `lab-002`, subnet `private`, Auto-assign public IP **Disable** |
| Security group | `private-sg`: SSH TCP 22 **hanya dari 192.168.100.0/24** (subnet public) |

![lab-002-scrn-17](images/lab-002-scrn-17.png)
_Gambar 17. Name dan AMI instance private._

![lab-002-scrn-18](images/lab-002-scrn-18.png)
_Gambar 18. Instance type, key pair `lab-002`, VPC dan subnet `private`._

![lab-002-scrn-19](images/lab-002-scrn-19.png)
_Gambar 19. Public IP Disable; `private-sg` hanya mengizinkan SSH dari 192.168.100.0/24._

![lab-002-scrn-20](images/lab-002-scrn-20.png)
_Gambar 20. Instance private berhasil di-launch (i-0143336388ed95b9e)._

![lab-002-scrn-21](images/lab-002-scrn-21.png)
_Gambar 21. Kedua instance Running dan lulus status check. Hanya bastion yang punya public IP (3.27.9.6)._

![lab-002-scrn-22](images/lab-002-scrn-22.png)
_Gambar 22. Detail bastion: public IP 3.27.9.6, private IP 192.168.100.188._

![lab-002-scrn-23](images/lab-002-scrn-23.png)
_Gambar 23. Detail instance private: tanpa public IP, private IP 192.168.200.83._

## Pengujian & Validasi

Dari Windows PowerShell (Run as administrator, karena perlu menyalakan service ssh-agent):

```powershell
Get-Service ssh-agent | Set-Service -StartupType Manual
Start-Service ssh-agent
cd $HOME\Downloads
icacls .\lab-002.pem /inheritance:r
icacls .\lab-002.pem /grant:r "$($env:USERNAME):(R)"
ssh-add .\lab-002.pem            # pengganti ssh-add -K di macOS
ssh -A ec2-user@3.27.9.6         # masuk ke bastion dengan agent forwarding
```

Di dalam bastion:

```bash
ssh 192.168.200.83               # lompat ke instance private (tanpa -i, kunci dari agent)
hostname -I                      # 192.168.200.83
ping -c 3 8.8.8.8                # gagal: private subnet tidak punya jalur internet
exit; exit
```

![lab-002-scrn-24](images/lab-002-scrn-24.png)
_Gambar 24. ssh-agent dinyalakan, izin file kunci dibatasi, kunci ditambahkan ke agent._

![lab-002-scrn-25](images/lab-002-scrn-25.png)
_Gambar 25. Dari bastion (`ip-192-168-100-188`) berhasil masuk ke private (`ip-192-168-200-83`). `ping 8.8.8.8` = 100% packet loss._

![lab-002-scrn-26](images/lab-002-scrn-26.png)
_Gambar 26. Keluar dari kedua instance, kunci dihapus dari agent (`ssh-add -D`), dan file `.pem` dihapus dari laptop._

| Uji | Hasil yang diharapkan | Hasil |
| --- | --- | --- |
| SSH laptop → bastion | Berhasil (public IP + SG port 22) | ✅ |
| SSH bastion → private tanpa file `.pem` di bastion | Berhasil lewat agent forwarding | ✅ |
| Private instance punya public IP? | Tidak | ✅ (kosong) |
| Private instance akses internet (`ping 8.8.8.8`) | Gagal (tidak ada route ke IGW / NAT) | ✅ 100% loss |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Instance `lab-002-bastion`, `lab-002-private` | Terminated |
| 2 | Security group `bastion-sg`, `private-sg` | Deleted |
| 3 | Key pair `lab-002` | Deleted |
| 4 | VPC `lab-002` (ikut menghapus 2 subnet, route table `public`, IGW) | Deleted ("lab-002 and 4 other resources") |

Urutan penting: security group tidak bisa dihapus selama masih dipakai instance, dan VPC tidak bisa dihapus selama masih ada instance di dalamnya. Default VPC (172.31.0.0/16) tidak dihapus.

![lab-002-scrn-27](images/lab-002-scrn-27.png)
_Gambar 27. Kedua instance shutting-down._

![lab-002-scrn-28](images/lab-002-scrn-28.png)
_Gambar 28. Kedua instance Terminated._

![lab-002-scrn-29](images/lab-002-scrn-29.png)
_Gambar 29. `private-sg` dan `bastion-sg` berhasil dihapus._

![lab-002-scrn-30](images/lab-002-scrn-30.png)
_Gambar 30. Tersisa hanya security group `default`._

![lab-002-scrn-31](images/lab-002-scrn-31.png)
_Gambar 31. Key pair `lab-002` dihapus._

![lab-002-scrn-32](images/lab-002-scrn-32.png)
_Gambar 32. VPC `lab-002` dan 4 resource terkait dihapus._

![lab-002-scrn-33](images/lab-002-scrn-33.png)
_Gambar 33. Tersisa hanya default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Panduan memakai `ssh-add -K` | Opsi `-K` khusus macOS | Di Windows: nyalakan service `ssh-agent` (admin), lalu `ssh-add .\lab-002.pem` |
| Service ssh-agent Windows default *Disabled* | Pengaturan bawaan Windows | `Set-Service -StartupType Manual` lalu `Start-Service` |
| Tombol "Launch more instances" tidak ada | Tampilan Console berbeda | View all instances → Launch instances |

## Kesimpulan

Sebuah subnet disebut public atau private bukan karena namanya, tetapi karena **route table**-nya: subnet yang punya route `0.0.0.0/0 → Internet Gateway` adalah public, sedangkan yang tidak punya adalah private. Server di private subnet tidak bisa dijangkau langsung dari internet. Satu-satunya jalan masuk adalah lewat bastion host, dan security group private hanya menerima SSH dari subnet bastion. Dengan agent forwarding, kunci privat tetap aman di laptop dan tidak perlu disalin ke bastion.
