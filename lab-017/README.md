# Lab-017 — Snapshot an EBS Volume

Tingkat kesulitan: 2 · Tanggal: 11 Desember 2026 · Status: ✅ selesai (Challenge enkripsi tidak dikerjakan)
Region: Asia Pacific (Sydney) `ap-southeast-2` · AZ: `ap-southeast-2a` → `ap-southeast-2b`

## Tujuan

Memindahkan data EBS volume dari satu Availability Zone ke AZ lain. EBS volume hanya bisa di-attach ke instance di AZ-nya sendiri, jadi caranya: buat **snapshot** volume (snapshot berlaku di tingkat region), lalu buat **volume baru dari snapshot** di AZ tujuan.

## Diagram Arsitektur

![lab-017-arch-01](images/lab-017-arch-01.png)
_Diagram dibuat sendiri sesuai pengerjaan: volume di 2a → snapshot (region) → volume baru di 2b._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| EBS volume | Block storage yang terikat pada satu AZ | `lab017-data` di 2a, `lab017-data-2b` di 2b |
| EBS snapshot | Salinan *point-in-time* volume, disimpan di S3, berlaku untuk satu region | `lab017-snap` (`snap-0251557b19faff87f`) |
| Snapshot inkremental | Hanya blok yang terisi data yang disimpan | Volume 2 GiB → snapshot 101 MiB |
| Create volume from snapshot | Membuat volume baru berisi data snapshot di AZ mana pun dalam region | Volume baru dibuat di `ap-southeast-2b` |
| Filesystem UUID | Identitas filesystem, ikut tersalin lewat snapshot | `81fc9d1c-1968-4fdd-886f-8eab3ec9a472` |

## Perbedaan dari Panduan

| Panduan | Pengerjaan | Alasan |
| --- | --- | --- |
| VPC lab sendiri | Default VPC 172.31.0.0/16 | Lab hanya butuh satu subnet publik per AZ |
| Disk `xvdb` | Disk `nvme1n1` | t3.micro memakai NVMe (Nitro) |
| SSH dari "My IP" | SSH dari `140.213.0.0/16` | "My IP" terdeteksi IPv6; IPv4 Telkomsel berganti-ganti |
| Challenge enkripsi | Tidak dikerjakan | Dilewati atas pilihan sendiri |

## Langkah-langkah

### Persiapan — Dua instance di AZ berbeda

`lab017-ec2-a` di **ap-southeast-2a** dan `lab017-ec2-b` di **ap-southeast-2b**: Amazon Linux 2023, t3.micro, key pair `lab017-key`, security group `lab017-sg` (SSH 22 dari `140.213.0.0/16`).

![lab-017-scrn-01](images/lab-017-scrn-01.png)
_Gambar 1. Launch lab017-ec2-a: Amazon Linux 2023._

![lab-017-scrn-02](images/lab-017-scrn-02.png)
_Gambar 2. t3.micro, key pair lab017-key, AZ ap-southeast-2a, security group baru lab017-sg._

![lab-017-scrn-03](images/lab-017-scrn-03.png)
_Gambar 3. Rule SSH dari 140.213.0.0/16; storage root 8 GiB._

![lab-017-scrn-04](images/lab-017-scrn-04.png)
_Gambar 4. lab017-ec2-a berhasil di-launch (i-08f1778c1779d5140)._

![lab-017-scrn-05](images/lab-017-scrn-05.png)
_Gambar 5. lab017-ec2-b: AZ ap-southeast-2b (apse2-az3) dengan security group lab017-sg yang sudah ada._

![lab-017-scrn-06](images/lab-017-scrn-06.png)
_Gambar 6. File lab017-key.pem dipindah ke folder kerja dan dikunci dengan icacls._

Volume data dibuat di 2a lalu di-attach ke EC2-A:

![lab-017-scrn-07](images/lab-017-scrn-07.png)
_Gambar 7. Create volume: gp3, 2 GiB, AZ ap-southeast-2a, tanpa snapshot._

![lab-017-scrn-08](images/lab-017-scrn-08.png)
_Gambar 8. Tidak dienkripsi; tag Name = lab017-data._

![lab-017-scrn-09](images/lab-017-scrn-09.png)
_Gambar 9. Attach lab017-data ke lab017-ec2-a sebagai /dev/sdf._

![lab-017-scrn-10](images/lab-017-scrn-10.png)
_Gambar 10. Volume berhasil di-attach (vol-0d5a0e77940c2c720)._

![lab-017-scrn-11](images/lab-017-scrn-11.png)
_Gambar 11. Dua instance Running: EC2-A di 2a (3.107.195.59), EC2-B di 2b (16.179.65.102)._

### Isi volume di EC2-A

```bash
lsblk
sudo mkfs.ext4 /dev/nvme1n1
mkdir data
sudo mount /dev/nvme1n1 data
sudo touch data/test1.txt data/test2.txt data/test3.txt
echo "Dibuat di lab017-ec2-a (AZ 2a) oleh Bram 43324002 - $(date)" | sudo tee data/test1.txt
ls -l data
sudo blkid /dev/nvme1n1
hostname
sudo umount data && sync && exit
```

![lab-017-scrn-12](images/lab-017-scrn-12.png)
_Gambar 12. EC2-A (ip-172-31-14-104): format ext4, UUID 81fc9d1c-1968-4fdd-886f-8eab3ec9a472, file test1–3 dibuat._

Sesuai panduan, EC2-A kemudian di-terminate.

![lab-017-scrn-13](images/lab-017-scrn-13.png)
_Gambar 13. lab017-ec2-a di-terminate; lab017-ec2-b tetap berjalan di 2b._

### Step 1 — Membuat snapshot

**Volumes → lab017-data → Actions → Create snapshot**, deskripsi `lab017 snapshot dari AZ 2a`, tag `Name = lab017-snap`. Setelah status *Completed*, volume asli dihapus.

![lab-017-scrn-14](images/lab-017-scrn-14.png)
_Gambar 14. Snapshot snap-0251557b19faff87f berhasil dibuat dari vol-0d5a0e77940c2c720._

![lab-017-scrn-15](images/lab-017-scrn-15.png)
_Gambar 15. Snapshot lab017-snap Completed 100%: full size 101 MiB dari volume 2 GiB, Not encrypted._

![lab-017-scrn-16](images/lab-017-scrn-16.png)
_Gambar 16. Volume asli lab017-data dihapus setelah snapshot selesai._

### Step 2 — Membuat volume dari snapshot di AZ lain

**Snapshots → lab017-snap → Actions → Create volume from snapshot.** Percobaan pertama masih memakai AZ default 2a, sehingga volume tidak bisa di-attach ke EC2-B. Ini justru membuktikan bahwa EBS terikat pada AZ.

![lab-017-scrn-17](images/lab-017-scrn-17.png)
_Gambar 17. Percobaan pertama: AZ masih ap-southeast-2a (belum diganti)._

![lab-017-scrn-18](images/lab-017-scrn-18.png)
_Gambar 18. Tag lab017-data-2b._

![lab-017-scrn-19](images/lab-017-scrn-19.png)
_Gambar 19. Volume vol-0578bd07d5f4a74a3 terbuat, tetapi di AZ 2a._

![lab-017-scrn-20](images/lab-017-scrn-20.png)
_Gambar 20. Attach dari volume 2a: "No matching running or stopped instances in apse2-az1". EC2-B di 2b tidak bisa dipilih._

Volume yang salah AZ dihapus, lalu dibuat ulang di **ap-southeast-2b**:

![lab-017-scrn-21](images/lab-017-scrn-21.png)
_Gambar 21. Volume salah AZ (vol-0578bd07d5f4a74a3) dihapus._

![lab-017-scrn-22](images/lab-017-scrn-22.png)
_Gambar 22. Create volume from snapshot dengan AZ apse2-az3 (ap-southeast-2b)._

![lab-017-scrn-23](images/lab-017-scrn-23.png)
_Gambar 23. Tag lab017-data-2b._

### Step 3 — Attach ke EC2-B

![lab-017-scrn-24](images/lab-017-scrn-24.png)
_Gambar 24. Volume 2b (vol-0b6601a65830c3411) bisa di-attach ke lab017-ec2-b._

![lab-017-scrn-25](images/lab-017-scrn-25.png)
_Gambar 25. lab017-data-2b In-use di apse2-az3, kolom Snapshot ID berisi snap-0251557b1…_

## Pengujian & Validasi

Volume di-mount di EC2-B **tanpa `mkfs`**:

```bash
lsblk
sudo blkid /dev/nvme1n1
mkdir data
sudo mount /dev/nvme1n1 data
ls -l data
cat data/test1.txt
hostname
# AZ instance dari metadata (IMDSv2)
curl -s -H "X-aws-ec2-metadata-token: $(curl -s -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 60')" http://169.254.169.254/latest/meta-data/placement/availability-zone
```

![lab-017-scrn-26](images/lab-017-scrn-26.png)
_Gambar 26. EC2-B (ip-172-31-46-83, AZ ap-southeast-2b): UUID sama, file test1–3 dari 13:00/13:01 masih ada, isi test1 "AZ 2a"._

| Bukti | EC2-A / volume asli | EC2-B / volume dari snapshot | Arti |
| --- | --- | --- | --- |
| AZ | ap-southeast-2a | ap-southeast-2b (IMDS) | Pindah AZ |
| Hostname | ip-172-31-14-104 | ip-172-31-46-83 | Mesin berbeda |
| Volume ID | vol-0d5a0e77940c2c720 | vol-0b6601a65830c3411 | Volume berbeda |
| UUID filesystem | 81fc9d1c-1968-… | sama | Isi disalin utuh lewat snapshot |
| File | test1–3 (13:00/13:01 UTC) | sama | Data utuh |
| Attach volume 2a ke EC2-B | — | ditolak (tidak ada instance di AZ itu) | EBS terikat AZ |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Mount di EC2-B | `sudo umount data`, `exit` |
| 2 | `lab017-ec2-b` | Terminated (EC2-A sudah Terminated sebelumnya) |
| 3 | `lab017-data-2b` | Dihapus; root volume EC2-B ikut hilang → *no volumes in this region* |
| 4 | Snapshot `lab017-snap` | Dihapus → *no snapshots in this Region* (snapshot tetap dikenai biaya bila dibiarkan) |
| 5 | `lab017-sg` | Successfully deleted |
| 6 | Key pair `lab017-key` | Dihapus |
| 7 | `lab017-key.pem` | `Test-Path` = False |

![lab-017-scrn-27](images/lab-017-scrn-27.png)
_Gambar 27. Unmount dan keluar dari EC2-B._

![lab-017-scrn-28](images/lab-017-scrn-28.png)
_Gambar 28. lab017-ec2-b di-terminate._

![lab-017-scrn-29](images/lab-017-scrn-29.png)
_Gambar 29. Saat EC2-B shutting-down: root volume dan lab017-data-2b terlepas._

![lab-017-scrn-30](images/lab-017-scrn-30.png)
_Gambar 30. Kedua volume berstatus Available._

![lab-017-scrn-31](images/lab-017-scrn-31.png)
_Gambar 31. lab017-data-2b dihapus; tidak ada volume di region._

![lab-017-scrn-32](images/lab-017-scrn-32.png)
_Gambar 32. Snapshot snap-0251557b19faff87f dihapus._

![lab-017-scrn-33](images/lab-017-scrn-33.png)
_Gambar 33. Security group lab017-sg dihapus (daftar belum di-refresh)._

![lab-017-scrn-34](images/lab-017-scrn-34.png)
_Gambar 34. Key pair lab017-key dihapus._

![lab-017-scrn-35](images/lab-017-scrn-35.png)
_Gambar 35. File lab017-key.pem dihapus dari laptop._

## Challenge (tidak dikerjakan)

Langkah yang diminta panduan untuk volume terenkripsi: snapshot volume → **Copy snapshot** dengan opsi *Encrypt this snapshot* (KMS key `aws/ebs`) → **Create volume** dari snapshot terenkripsi. Volume EBS tidak bisa langsung diubah dari tidak terenkripsi menjadi terenkripsi; jalurnya harus lewat salinan snapshot.

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Volume dari snapshot tidak bisa di-attach ke EC2-B | AZ di form masih default 2a | Hapus, buat ulang dengan AZ 2b |
| Root volume EC2-B masih tampil Available | Proses terminate belum selesai | Tunggu; terhapus otomatis (Delete on termination = Yes) |
| SG masih tampil setelah dihapus | Daftar belum di-refresh | Refresh |
| Disk `nvme1n1`, bukan `xvdb` | Instance Nitro | Cek `lsblk` |

## Kesimpulan

EBS volume terikat pada satu AZ, dibuktikan dengan volume dari AZ 2a yang tidak bisa di-attach ke instance di 2b. Snapshot menyimpan salinan volume di tingkat region, sehingga bisa dipakai untuk membuat volume baru di AZ mana pun dalam region yang sama. Hasilnya, data (UUID, file, isi, timestamp) tersalin utuh ke AZ 2b. Snapshot hanya menyimpan blok yang terisi (101 MiB dari 2 GiB) dan harus dihapus saat cleanup karena tetap dikenai biaya penyimpanan.
