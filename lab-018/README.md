# Lab-018 — Creating and Sharing an NFS File System via EFS

Tingkat kesulitan: 2 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2` · AZ: `ap-southeast-2a` dan `ap-southeast-2b`

## Tujuan

Membuat file system NFS terkelola dengan **Amazon EFS**, lalu me-mount-nya di dua EC2 yang berada di AZ berbeda. Keduanya harus bisa membaca dan menulis file yang sama **secara bersamaan**.

## Diagram Arsitektur

![lab-018-arch-01](images/lab-018-arch-01.png)
_Diagram dibuat sendiri sesuai pengerjaan: satu EFS regional, satu mount target per AZ, dua EC2 di 2a dan 2b._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Amazon EFS | File system NFS terkelola, elastis, bisa di-mount banyak instance sekaligus | `lab018-efs` (`fs-0a01e086de8b9db24`) |
| Regional | Data disimpan redundan di beberapa AZ | Tipe file system |
| Mount target | Endpoint NFS (ENI + IP privat) di setiap AZ | 2a `172.31.14.196`, 2b `172.31.36.198`, 2c `172.31.30.129` |
| SG self-reference | Rule yang sumbernya SG itu sendiri: semua anggota SG boleh saling akses | `nfs-access`: NFS 2049 dari `nfs-access` |
| `amazon-efs-utils` | Helper `mount -t efs`; versi baru mengenkripsi koneksi dengan TLS lewat proxy lokal | Terlihat sebagai `127.0.0.1:/` di `df` |
| EBS vs EFS | EBS: satu instance, satu AZ. EFS: banyak instance, lintas AZ | Dibandingkan dengan Lab-016/017 |

## Perbedaan dari Panduan

| Panduan | Pengerjaan | Alasan |
| --- | --- | --- |
| VPC lab sendiri | Default VPC (DNS resolution & hostnames sudah Enabled) | Sudah memenuhi syarat Step 1 |
| `yum update -y; yum install -y amazon-efs-utils` | `dnf install -y amazon-efs-utils` ([files/user-data.sh](files/user-data.sh)) | Amazon Linux 2023 memakai `dnf` |
| Create file system (cepat) | **Customize**; SG mount target diganti ke `nfs-access`; automatic backups dimatikan | Mode cepat memakai SG default (instance tidak bisa mount) dan membuat backup yang tetap ditagih |
| `sudo mount -t efs fs-…:/ data` | `sudo mount -t efs -o mounttargetip=<IP AZ sendiri> fs-…:/ data` | DNS EFS belum ter-resolve beberapa menit setelah mount target dibuat |
| SSH dari "My IP" | SSH dari `140.213.0.0/16` | "My IP" terdeteksi IPv6; IPv4 Telkomsel berganti-ganti |

## Langkah-langkah

### Step 1 — VPC setup

![lab-018-scrn-01](images/lab-018-scrn-01.png)
_Gambar 1. Your VPCs: hanya default VPC vpc-099eab59f8c924218 (172.31.0.0/16)._

![lab-018-scrn-02](images/lab-018-scrn-02.png)
_Gambar 2. DNS hostnames dan DNS resolution Enabled; Default VPC = Yes; subnet di 2a, 2b, 2c._

### Step 2 — Security group `nfs-access`

SG dibuat dengan rule SSH, lalu diberi rule NFS (2049) yang sumbernya SG itu sendiri.

![lab-018-scrn-03](images/lab-018-scrn-03.png)
_Gambar 3. Create security group nfs-access dengan rule SSH dari 140.213.0.0/16._

![lab-018-scrn-04](images/lab-018-scrn-04.png)
_Gambar 4. nfs-access (sg-02988f7b1e4598b24) berhasil dibuat._

![lab-018-scrn-05](images/lab-018-scrn-05.png)
_Gambar 5. Tambah rule NFS 2049 dengan source sg-02988f7b1e4598b24 (self-reference)._

### Step 3 — Launch dua EC2 dengan user data

```bash
#!/bin/bash
dnf install -y amazon-efs-utils
```

![lab-018-scrn-06](images/lab-018-scrn-06.png)
_Gambar 6. lab018-ec2-a: AZ ap-southeast-2a, SG nfs-access._

![lab-018-scrn-07](images/lab-018-scrn-07.png)
_Gambar 7. User data lab018-ec2-a._

![lab-018-scrn-08](images/lab-018-scrn-08.png)
_Gambar 8. Launch lab018-ec2-b (Amazon Linux 2023)._

![lab-018-scrn-09](images/lab-018-scrn-09.png)
_Gambar 9. lab018-ec2-b: AZ ap-southeast-2b, SG nfs-access._

![lab-018-scrn-10](images/lab-018-scrn-10.png)
_Gambar 10. User data lab018-ec2-b._

![lab-018-scrn-11](images/lab-018-scrn-11.png)
_Gambar 11. Dua instance berjalan: EC2-A di 2a (15.135.202.200), EC2-B di 2b (52.65.238.207)._

### Step 4 — Membuat file system EFS (Customize)

![lab-018-scrn-12](images/lab-018-scrn-12.png)
_Gambar 12. Dialog Create file system: pengaturan rekomendasi (backup aktif, SG default). Dipilih Customize._

![lab-018-scrn-13](images/lab-018-scrn-13.png)
_Gambar 13. Nama lab018-efs, tipe Regional, automatic backups dimatikan, enkripsi at rest aktif._

![lab-018-scrn-14](images/lab-018-scrn-14.png)
_Gambar 14. Throughput mode Elastic._

![lab-018-scrn-15](images/lab-018-scrn-15.png)
_Gambar 15. Network access sebelum diubah: ketiga mount target memakai SG default._

![lab-018-scrn-16](images/lab-018-scrn-16.png)
_Gambar 16. Sesudah diubah: ketiga mount target memakai SG nfs-access._

![lab-018-scrn-17](images/lab-018-scrn-17.png)
_Gambar 17. File system policy dibiarkan kosong._

![lab-018-scrn-18](images/lab-018-scrn-18.png)
_Gambar 18. Review: General Purpose, Elastic, encrypted, automatic backups No, Regional._

![lab-018-scrn-19](images/lab-018-scrn-19.png)
_Gambar 19. Review: mount target 2a/2b/2c dengan SG sg-02988f7b1e4598b24._

![lab-018-scrn-20](images/lab-018-scrn-20.png)
_Gambar 20. lab018-efs (fs-0a01e086de8b9db24) Available._

### Step 5 — Mount di EC2-A

Percobaan pertama gagal: `Failed to resolve "fs-0a01e086de8b9db24.efs.ap-southeast-2.amazonaws.com"`. DNS name EFS belum aktif walaupun mount target sudah Available. Karena perintah tulis dijalankan berurutan, file uji sempat tertulis ke disk lokal; file itu dihapus sebelum mount ulang.

![lab-018-scrn-21](images/lab-018-scrn-21.png)
_Gambar 21. amazon-efs-utils 4.0.1 terpasang (user data berhasil); mount gagal karena DNS belum ter-resolve; df masih menunjukkan disk root xfs._

![lab-018-scrn-22](images/lab-018-scrn-22.png)
_Gambar 22. File uji yang tertulis di disk lokal dihapus._

![lab-018-scrn-23](images/lab-018-scrn-23.png)
_Gambar 23. Detail EFS: DNS name, dan tiga mount target Available dengan IP 172.31.14.196 / 172.31.36.198 / 172.31.30.129._

![lab-018-scrn-24](images/lab-018-scrn-24.png)
_Gambar 24. getent masih kosong dan mount via DNS masih gagal._

Solusinya adalah mount langsung ke IP mount target di AZ yang sama, opsi resmi `amazon-efs-utils`:

```bash
sudo rm -f data/*
sudo mount -t efs -o mounttargetip=172.31.14.196 fs-0a01e086de8b9db24:/ data
df -hT data          # harus nfs4
sudo touch data/test1.txt data/test2.txt data/test3.txt
echo "Ditulis dari lab018-ec2-a (AZ 2a) - $(hostname) - $(date)" | sudo tee data/dari-a.txt
ls -l data
```

![lab-018-scrn-25](images/lab-018-scrn-25.png)
_Gambar 25. Mount via mounttargetip berhasil: 127.0.0.1:/ nfs4 8.0E (TLS lewat proxy efs-utils); file uji ditulis ke EFS._

## Pengujian & Validasi

### Akses dari EC2-B (AZ 2b)

Di EC2-B, DNS EFS sudah ter-resolve ke **172.31.36.198**, yaitu mount target di AZ 2b. Ini membuktikan satu nama DNS diarahkan ke mount target di AZ instance masing-masing.

```bash
getent hosts fs-0a01e086de8b9db24.efs.ap-southeast-2.amazonaws.com
sudo mount -t efs -o mounttargetip=172.31.36.198 fs-0a01e086de8b9db24:/ data
ls -l data
cat data/dari-a.txt
echo "Ditulis dari lab018-ec2-b (AZ 2b) - $(hostname) - $(date)" | sudo tee data/dari-b.txt
```

![lab-018-scrn-26](images/lab-018-scrn-26.png)
_Gambar 26. EC2-B (ip-172-31-34-110): DNS ter-resolve ke 172.31.36.198, file buatan EC2-A langsung terlihat, dari-b.txt ditulis._

### Akses bersamaan

EC2-B menulis ke `data/bersama.log` setiap 2 detik selama 60 detik di background. Pada saat yang sama, EC2-A menulis ke file yang sama setiap 2 detik.

```bash
# EC2-B
setsid nohup bash -c 'for i in $(seq 1 30); do echo "B ($(hostname -s)) baris $i $(date +%T)" | sudo tee -a /home/ec2-user/data/bersama.log >/dev/null; sleep 2; done' >/dev/null 2>&1 &
# EC2-A
for i in $(seq 1 10); do echo "A ($(hostname -s)) baris $i $(date +%T)" | sudo tee -a data/bersama.log; sleep 2; done
cat data/bersama.log
```

![lab-018-scrn-27](images/lab-018-scrn-27.png)
_Gambar 27. Transkrip terminal EC2-A (dirender ulang dari output yang ditempel karena SS tidak sempat diambil): baris A dan B berselang-seling antara 13:56:21 dan 13:56:40._

| Bukti | Hasil | Arti |
| --- | --- | --- |
| `df -hT data` | `nfs4`, 8.0E | Yang ter-mount adalah EFS, bukan disk lokal |
| EC2-B `ls` / `cat dari-a.txt` | File EC2-A langsung terlihat | Satu file system dipakai dua instance |
| `getent` di EC2-B | 172.31.36.198 (mount target 2b) | DNS EFS diarahkan ke mount target di AZ yang sama |
| `bersama.log` | Baris A (ip-172-31-6-111) dan B (ip-172-31-34-110) berselang-seling | Akses tulis bersamaan lintas AZ |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Mount EFS di EC2-A | `sudo umount data`, `exit` |
| 2 | `lab018-ec2-a`, `lab018-ec2-b` | Terminated |
| 3 | `lab018-efs` | Dihapus (konfirmasi dengan ID); mount target ikut terhapus → File systems (0) |
| 4 | SG `nfs-access` | Successfully deleted |
| 5 | Key pair `lab018-key` | Dihapus |
| 6 | `lab018-key.pem` | `Test-Path` = False |

![lab-018-scrn-28](images/lab-018-scrn-28.png)
_Gambar 28. Kedua instance lab018 di-terminate._

![lab-018-scrn-29](images/lab-018-scrn-29.png)
_Gambar 29. Dialog Delete file system (konfirmasi dengan ID)._

![lab-018-scrn-30](images/lab-018-scrn-30.png)
_Gambar 30. EFS fs-0a01e086de8b9db24 dihapus; File systems (0)._

![lab-018-scrn-31](images/lab-018-scrn-31.png)
_Gambar 31. Security group nfs-access dihapus (daftar belum di-refresh)._

![lab-018-scrn-32](images/lab-018-scrn-32.png)
_Gambar 32. Key pair lab018-key dihapus._

![lab-018-scrn-33](images/lab-018-scrn-33.png)
_Gambar 33. File lab018-key.pem dihapus dari laptop._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| `Failed to resolve fs-….efs…amazonaws.com` | Record DNS EFS belum aktif beberapa menit setelah mount target dibuat | `-o mounttargetip=<IP mount target AZ sendiri>`; beberapa menit kemudian DNS sudah ter-resolve |
| File uji tertulis ke disk lokal | Perintah tulis dijalankan walau mount gagal | Hapus file lokal; cek `df -hT` (harus `nfs4`) sebelum menulis |
| Pesan `botocore` saat mount gagal | Fallback efs-utils untuk mencari IP via API (paket botocore tidak terpasang) | Tidak diperlukan bila memakai `mounttargetip` |
| Token `sg-0298` tidak valid | Source SG terkunci sebelum ID lengkap | Ketik ID lengkap lalu pilih dari dropdown |
| Uji simultan pertama di satu jendela | Kedua loop dijalankan di sesi SSH yang sama | Loop B di background (`setsid nohup … &`), loop A di EC2-A |
| `.pem` tidak ditemukan | File belum dipindah dari Downloads | `Move-Item` + `icacls` sebelum SSH |

## Kesimpulan

EFS menyediakan satu file system NFS yang bisa di-mount banyak instance di AZ berbeda secara bersamaan, sesuatu yang tidak bisa dilakukan EBS (Lab-016/017). Kunci konfigurasinya ada di security group: mount target dan instance sama-sama anggota `nfs-access`, dengan rule NFS 2049 dari SG itu sendiri. Pengujian membuktikan file yang ditulis EC2-A di 2a langsung terbaca di EC2-B di 2b, dan keduanya bisa menulis ke file yang sama secara bersamaan.
