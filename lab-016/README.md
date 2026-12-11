# Lab-016 — Moving an EBS Volume Between EC2 Instances

Tingkat kesulitan: 1 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2` · AZ: `ap-southeast-2a`

## Tujuan

Menunjukkan bahwa EBS volume data dapat dipindahkan dari satu instance EC2 ke instance lain. Volume non-boot tidak ikut terhapus saat instance di-*terminate*, sehingga isinya tetap utuh setelah volume di-attach ke instance baru.

## Diagram Arsitektur

![lab-016-arch-01](images/lab-016-arch-01.png)
_Diagram dibuat sendiri sesuai pengerjaan: default VPC, satu AZ, dua instance bergantian memakai volume yang sama._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| EBS volume | Block storage jaringan yang di-attach ke satu instance EC2 | `lab016-data`, gp3, 2 GiB |
| Availability Zone | EBS volume hanya bisa di-attach ke instance di AZ yang sama | Semua di `ap-southeast-2a` |
| Delete on termination (DoT) | Penanda apakah volume ikut dihapus saat instance di-terminate | Root = Yes, `lab016-data` = No |
| Device name vs nama di Linux | Konsole menulis `/dev/sdf`; instance Nitro (t3) menampilkannya sebagai NVMe | `/dev/sdf` → `nvme1n1` |
| Filesystem UUID | Identitas unik filesystem; tetap sama walau volume pindah instance | `8bc06e5a-523c-4d11-a699-4b97f18edc6c` |

## Perbedaan dari Panduan

| Panduan | Pengerjaan | Alasan |
| --- | --- | --- |
| VPC lab sendiri (192.168.0.0/16) | Default VPC 172.31.0.0/16 | Lab hanya butuh satu subnet publik; lebih cepat dan bersih |
| Volume ditambah saat *Add Storage* | Volume dibuat terpisah (**Create volume**) lalu di-attach | Instance #1 terlanjur ter-launch hanya dengan root volume; hasilnya sama, volume data terpisah dari root |
| Disk tampil sebagai `xvdb` | Disk tampil sebagai `nvme1n1` | t3.micro memakai driver NVMe (Nitro) |
| — | AZ dikunci `ap-southeast-2a` untuk kedua instance | Syarat attach EBS |
| SSH dari "My IP" | SSH dari `140.213.0.0/16` | "My IP" terdeteksi IPv6, sedangkan instance hanya punya IPv4 publik; IPv4 Telkomsel berganti-ganti |

## Langkah-langkah

### Step 1 — Launch EC2 #1 dan membuat EBS volume

Instance `lab016-ec2-1`: Amazon Linux 2023, t3.micro, key pair baru `lab016-key` (.pem), AZ `ap-southeast-2a`, security group baru `lab016-sg` (SSH 22 dari `140.213.0.0/16`).

![lab-016-scrn-01](images/lab-016-scrn-01.png)
_Gambar 1. Launch lab016-ec2-1: Amazon Linux 2023, t3.micro._

![lab-016-scrn-02](images/lab-016-scrn-02.png)
_Gambar 2. Network: default VPC, AZ ap-southeast-2a, public IP Enable, lab016-sg dengan SSH dari 140.213.0.0/16._

![lab-016-scrn-03](images/lab-016-scrn-03.png)
_Gambar 3. lab016-ec2-1 Running 3/3 di ap-southeast-2a (IP publik 3.107.95.136)._

![lab-016-scrn-04](images/lab-016-scrn-04.png)
_Gambar 4. Storage instance #1 hanya root volume 8 GiB (/dev/xvda, Delete on termination Yes)._

Volume data dibuat lewat **EC2 → Volumes → Create volume** di AZ yang sama, lalu di-attach ke instance #1.

![lab-016-scrn-05](images/lab-016-scrn-05.png)
_Gambar 5. Create volume: gp3, 2 GiB, AZ apse2-az1 (ap-southeast-2a), tanpa snapshot._

![lab-016-scrn-06](images/lab-016-scrn-06.png)
_Gambar 6. Tag Name = lab016-data._

![lab-016-scrn-07](images/lab-016-scrn-07.png)
_Gambar 7. Volume vol-02952371617e1b571 berhasil dibuat._

![lab-016-scrn-08](images/lab-016-scrn-08.png)
_Gambar 8. Dua volume di AZ yang sama: lab016-data (2 GiB) dan root instance #1 (8 GiB)._

![lab-016-scrn-09](images/lab-016-scrn-09.png)
_Gambar 9. Attach lab016-data ke lab016-ec2-1 sebagai /dev/sdf._

![lab-016-scrn-10](images/lab-016-scrn-10.png)
_Gambar 10. Volume berhasil di-attach ke i-050758ebc21c4c152._

### Step 2 — Format, mount, dan isi volume

```powershell
cd "$HOME\Downloads\aws pak panda"
icacls .\lab016-key.pem /inheritance:r
icacls .\lab016-key.pem /grant:r "$($env:USERNAME):(R)"
ssh -i .\lab016-key.pem ec2-user@3.107.95.136
```

```bash
lsblk
sudo mkfs.ext4 /dev/nvme1n1
mkdir data
sudo mount /dev/nvme1n1 data
df -h data
sudo touch data/test1.txt data/test2.txt data/test3.txt
echo "Dibuat di lab016-ec2-1 oleh Bram 43324002 - $(date)" | sudo tee data/test1.txt
ls -l data
sudo blkid /dev/nvme1n1
sudo umount data
```

![lab-016-scrn-11](images/lab-016-scrn-11.png)
_Gambar 11. SSH ke instance #1; lsblk menampilkan nvme1n1 2G tanpa mountpoint._

![lab-016-scrn-12](images/lab-016-scrn-12.png)
_Gambar 12. Format ext4 dan mount ke /home/ec2-user/data (2.0G)._

![lab-016-scrn-13](images/lab-016-scrn-13.png)
_Gambar 13. File test1–3 dibuat; UUID filesystem 8bc06e5a-523c-4d11-a699-4b97f18edc6c._

### Step 3 — Terminate EC2 #1

![lab-016-scrn-14](images/lab-016-scrn-14.png)
_Gambar 14. lab016-ec2-1 di-terminate (Shutting-down)._

![lab-016-scrn-15](images/lab-016-scrn-15.png)
_Gambar 15. Setelah terminate: root volume ikut terhapus, lab016-data tetap ada dengan status Available._

### Step 4 — Launch EC2 #2 dan attach volume lama

Instance `lab016-ec2-2` diluncurkan **tanpa volume tambahan**, dengan key `lab016-key`, security group `lab016-sg` yang sudah ada, dan AZ `ap-southeast-2a`.

![lab-016-scrn-16](images/lab-016-scrn-16.png)
_Gambar 16. Launch lab016-ec2-2 memakai key pair lab016-key yang sudah ada._

![lab-016-scrn-17](images/lab-016-scrn-17.png)
_Gambar 17. Network instance #2: AZ ap-southeast-2a, security group lab016-sg, storage hanya root 8 GiB._

![lab-016-scrn-18](images/lab-016-scrn-18.png)
_Gambar 18. lab016-ec2-1 Terminated, lab016-ec2-2 Running 3/3 (IP publik 3.27.247.38)._

![lab-016-scrn-19](images/lab-016-scrn-19.png)
_Gambar 19. lab016-data berhasil di-attach ke instance #2 (i-0ba1635682a01a585)._

## Pengujian & Validasi

Volume di-mount di instance #2 **tanpa `mkfs`** (format ulang akan menghapus isinya).

```bash
lsblk
sudo blkid /dev/nvme1n1
mkdir data
sudo mount /dev/nvme1n1 data
ls -l data
cat data/test1.txt
hostname
```

![lab-016-scrn-20](images/lab-016-scrn-20.png)
_Gambar 20. Di instance #2: UUID sama, file test1–3 bertanggal 08:45 masih ada, isi test1 dari instance #1, hostname berbeda._

| Bukti | Instance #1 | Instance #2 | Arti |
| --- | --- | --- | --- |
| Hostname | `ip-172-31-3-181` | `ip-172-31-15-96` | Mesin berbeda |
| UUID filesystem | `8bc06e5a-…-4b97f18edc6c` | sama | Disk yang sama |
| File | test1–3 dibuat 08:45 | test1–3 masih ada, jam 08:45 | Data utuh |
| Isi `test1.txt` | ditulis di instance #1 | terbaca sama | Tidak ada format ulang |
| Volume setelah terminate #1 | — | Available, lalu In-use | Volume non-boot tidak ikut terhapus |

## Cleanup

| Urutan | Resource | Cara | Hasil |
| --- | --- | --- | --- |
| 1 | Mount di instance #2 | `sudo umount data`, `exit` | Volume dilepas dengan rapi |
| 2 | `lab016-ec2-2` | Terminate | Terminated; root volume-nya ikut terhapus |
| 3 | `lab016-data` | Delete volume | "You currently have no volumes in this region" |
| 4 | `lab016-sg` | Delete security group | Successfully deleted (tersisa SG `default`) |
| 5 | `lab016-key` | Delete key pair | No key pairs |
| 6 | `lab016-key.pem` | `icacls (F)` → `Remove-Item` | `Test-Path` = False |

![lab-016-scrn-21](images/lab-016-scrn-21.png)
_Gambar 21. Terminate lab016-ec2-2._

![lab-016-scrn-22](images/lab-016-scrn-22.png)
_Gambar 22. Root volume instance #2 terhapus; tersisa lab016-data._

![lab-016-scrn-23](images/lab-016-scrn-23.png)
_Gambar 23. lab016-data dihapus; tidak ada volume di region._

![lab-016-scrn-24](images/lab-016-scrn-24.png)
_Gambar 24. Security group lab016-sg berhasil dihapus (daftar belum di-refresh)._

![lab-016-scrn-25](images/lab-016-scrn-25.png)
_Gambar 25. Key pair lab016-key dihapus._

![lab-016-scrn-26](images/lab-016-scrn-26.png)
_Gambar 26. File lab016-key.pem dihapus dari laptop._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| "My IP" terisi IPv6 | Laptop punya IPv6, instance hanya IPv4 publik | Source custom `140.213.0.0/16` |
| "The keypair already exists" | Tombol Create key pair terklik dua kali | Cek `.pem` sudah terunduh, pilih key yang ada |
| Instance #1 ter-launch tanpa volume tambahan | Form ter-submit sebelum Configure storage diisi | Create volume terpisah di AZ yang sama lalu attach |
| Volume baru belum tampil | Daftar belum di-refresh | Refresh; pastikan tidak memilih root volume |
| Disk bernama `nvme1n1`, bukan `xvdb` | Instance Nitro memakai NVMe | Selalu cek `lsblk` |
| SSH "Identity file not accessible" | PowerShell masih di `C:\WINDOWS\system32` | `cd` ke folder kerja dulu |
| `lsblk`/`sudo` error di PowerShell | Perintah Linux dijalankan di Windows karena SSH gagal | Pastikan prompt sudah `[ec2-user@...]$` |

## Kesimpulan

EBS volume adalah penyimpanan yang terpisah dari siklus hidup instance. Volume data dengan *Delete on termination = No* tetap ada setelah instance dihapus dan dapat di-attach ke instance lain di AZ yang sama. Di instance baru, volume cukup di-mount tanpa diformat, dan semua data (dibuktikan dengan UUID, timestamp, dan isi file yang sama) tetap utuh. Pola ini berguna untuk memindahkan data atau mengganti instance yang rusak tanpa kehilangan data.
