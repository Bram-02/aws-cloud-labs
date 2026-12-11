# Lab-014 — An S3 Bucket Accessed via an S3 Gateway Endpoint

Tingkat kesulitan: 2 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Menunjukkan bahwa EC2 di **private subnet** (tanpa internet, tanpa NAT Gateway) tetap dapat mengakses bucket S3 melalui **S3 Gateway Endpoint**.

## Diagram Arsitektur

![lab-014-arch-01](images/lab-014-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

Alur: laptop → bastion (public subnet) → EC2 private → S3 Gateway Endpoint → bucket S3.

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| VPC endpoint | Jalur privat dari VPC ke layanan AWS tanpa lewat internet | `lab014-s3-endpoint` |
| Gateway endpoint | Jenis endpoint untuk S3/DynamoDB; berupa **route** di route table, tanpa ENI, gratis | `vpce-0bb630edfb068cec6` |
| Prefix list | Daftar blok IP milik layanan AWS di satu region | `pl-6ca54005` = alamat S3 Sydney |
| IAM role + instance profile | Kredensial sementara untuk EC2, diambil otomatis lewat metadata (IMDS) | `lab014-ec2-s3-role` |
| Bastion host | Server loncatan di public subnet untuk SSH ke private | `lab-014-bastion` |

## Rancangan

| Resource | Nama | Detail |
| --- | --- | --- |
| VPC | lab-014 | 192.168.0.0/16 (vpc-0285af5e4bb89ead0) |
| Subnet | public / private | 192.168.100.0/24 / 192.168.200.0/24 |
| Route table | public / main (private) | `0.0.0.0/0 → IGW` / hanya `local` (+ route endpoint) |
| EC2 | lab-014-bastion / lab-014-private | t3.micro AL2023; 3.27.36.40 / 192.168.200.116 |
| Bucket | lab014-bram-43324002 | nama `lab014-bucket` di panduan unik global, jadi diganti |
| IAM role | lab014-ec2-s3-role | AmazonS3FullAccess, dipasang di EC2 private |

## Langkah-langkah

### Step 1 — Jaringan (seperti Lab-002)

![lab-014-scrn-01](images/lab-014-scrn-01.png)
_Gambar 1. Form Create VPC lab-014 (192.168.0.0/16)._

![lab-014-scrn-02](images/lab-014-scrn-02.png)
_Gambar 2. VPC lab-014 dibuat; main route table rtb-02b893a6b3c124bd0._

![lab-014-scrn-03](images/lab-014-scrn-03.png)
_Gambar 3. Attach IGW igw-0bac2937e0435cd3b ke VPC lab-014._

![lab-014-scrn-04](images/lab-014-scrn-04.png)
_Gambar 4. IGW lab-014 berstatus Attached._

![lab-014-scrn-05](images/lab-014-scrn-05.png)
_Gambar 5. Subnet public 192.168.100.0/24._

![lab-014-scrn-06](images/lab-014-scrn-06.png)
_Gambar 6. Subnet private 192.168.200.0/24._

![lab-014-scrn-07](images/lab-014-scrn-07.png)
_Gambar 7. Kedua subnet berhasil dibuat._

![lab-014-scrn-08](images/lab-014-scrn-08.png)
_Gambar 8. Auto-assign public IPv4 diaktifkan pada subnet public._

![lab-014-scrn-09](images/lab-014-scrn-09.png)
_Gambar 9. Route table public dibuat (awalnya hanya local)._

![lab-014-scrn-10](images/lab-014-scrn-10.png)
_Gambar 10. Route table public di-associate ke subnet public._

![lab-014-scrn-11](images/lab-014-scrn-11.png)
_Gambar 11. Main route table (dipakai subnet private) hanya berisi local._

![lab-014-scrn-12](images/lab-014-scrn-12.png)
_Gambar 12. Route table public: 0.0.0.0/0 → IGW ditambahkan._

### Step 2 — Bucket S3 dan IAM role

Panduan dosen meminta AWS CLI di EC2 dikonfigurasi dengan **access key**. Di lab ini dipakai **IAM role** (instance profile), yang merupakan praktik yang dianjurkan AWS untuk EC2: tidak ada secret key yang perlu disalin ke server, dan kredensialnya sementara serta berotasi otomatis. AWS CLI v2 sudah terpasang di Amazon Linux 2023.

![lab-014-scrn-13](images/lab-014-scrn-13.png)
_Gambar 13. Bucket lab014-bram-43324002 dibuat._

![lab-014-scrn-14](images/lab-014-scrn-14.png)
_Gambar 14. IAM role lab014-ec2-s3-role (trusted entity EC2, policy AmazonS3FullAccess) dibuat._

### Step 3 — Bastion dan EC2 private

![lab-014-scrn-15](images/lab-014-scrn-15.png)
_Gambar 15. Bastion: subnet public, public IP Enable, bastion-sg SSH dari 0.0.0.0/0._

![lab-014-scrn-16](images/lab-014-scrn-16.png)
_Gambar 16. Private: subnet private, public IP Disable, private-sg SSH hanya dari 192.168.100.0/24._

![lab-014-scrn-17](images/lab-014-scrn-17.png)
_Gambar 17. Private: IAM instance profile lab014-ec2-s3-role._

![lab-014-scrn-18](images/lab-014-scrn-18.png)
_Gambar 18. File lab-014.pem dipindah dan dikunci dengan icacls._

![lab-014-scrn-19](images/lab-014-scrn-19.png)
_Gambar 19. Kedua instance Running; hanya bastion yang punya public IP (3.27.36.40)._

![lab-014-scrn-20](images/lab-014-scrn-20.png)
_Gambar 20. Detail instance private: 192.168.200.116, tanpa public IP._

![lab-014-scrn-21](images/lab-014-scrn-21.png)
_Gambar 21. Detail bastion: public 3.27.36.40, private 192.168.100.243._

### Step 4 — Uji SEBELUM endpoint dibuat

```powershell
Start-Service ssh-agent
ssh-add .\lab-014.pem
ssh -A ec2-user@3.27.36.40        # bastion
```
```bash
ssh 192.168.200.116               # dari bastion ke private
ping -c 3 8.8.8.8
TOKEN=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/iam/info
aws configure set region ap-southeast-2
aws s3 ls --cli-connect-timeout 5 --cli-read-timeout 5
```

Hasilnya, role sudah terpasang (izin ada), tetapi `aws s3 ls` gagal *Connect timeout*, karena subnet private tidak punya jalur ke `s3.ap-southeast-2.amazonaws.com`.

![lab-014-scrn-22](images/lab-014-scrn-22.png)
_Gambar 22. SSH laptop → bastion → private dengan agent forwarding; ping 8.8.8.8 gagal (100% loss)._

![lab-014-scrn-23](images/lab-014-scrn-23.png)
_Gambar 23. SEBELUM endpoint: role terpasang (IMDS iam/info Success), tetapi aws s3 ls Connect timeout._

### Step 5 — Membuat S3 Gateway Endpoint

**VPC → Endpoints → Create endpoint**: AWS services → `com.amazonaws.ap-southeast-2.s3` (**Gateway**) → VPC `lab-014` → route table subnet private → Full access.

![lab-014-scrn-24](images/lab-014-scrn-24.png)
_Gambar 24. Create endpoint lab014-s3-endpoint, kategori AWS services._

![lab-014-scrn-25](images/lab-014-scrn-25.png)
_Gambar 25. Service com.amazonaws.ap-southeast-2.s3 tipe Gateway._

![lab-014-scrn-26](images/lab-014-scrn-26.png)
_Gambar 26. Endpoint dipasang ke route table subnet private (rtb-02b893a6b3c124bd0, Main)._

![lab-014-scrn-27](images/lab-014-scrn-27.png)
_Gambar 27. Policy endpoint Full access._

![lab-014-scrn-28](images/lab-014-scrn-28.png)
_Gambar 28. Endpoint vpce-0bb630edfb068cec6 berstatus Available._

![lab-014-scrn-29](images/lab-014-scrn-29.png)
_Gambar 29. Route table private kini berisi pl-6ca54005 (prefix list S3) → vpce-0bb630edfb068cec6._

## Pengujian & Validasi — SESUDAH endpoint

```bash
aws s3 ls
mkdir lab-014 && cd lab-014
echo "Halo dari EC2 private - file 1" > file1.txt
echo "Halo dari EC2 private - file 2" > file2.txt
aws s3 cp file1.txt s3://lab014-bram-43324002
aws s3 cp file2.txt s3://lab014-bram-43324002
aws s3 ls s3://lab014-bram-43324002
aws s3 cp s3://lab014-bram-43324002/file1.txt file1-copied-back.txt
cat file1-copied-back.txt
ping -c 3 8.8.8.8
curl -s -m 5 https://www.google.com > /dev/null && echo "internet: BISA" || echo "internet: TIDAK BISA"
```

![lab-014-scrn-30](images/lab-014-scrn-30.png)
_Gambar 30. SESUDAH endpoint: aws s3 ls, upload, dan download berhasil; ping dan curl ke internet tetap gagal._

| Uji (dari EC2 private) | Sebelum endpoint | Sesudah endpoint |
| --- | --- | --- |
| Role/kredensial (IMDS `iam/info`) | ✅ Success | ✅ |
| `aws s3 ls` | ❌ Connect timeout | ✅ bucket terlihat |
| Upload `file1.txt`, `file2.txt` | – | ✅ |
| Download → `file1-copied-back.txt` | – | ✅ isi sama |
| `ping 8.8.8.8` | ❌ 100% loss | ❌ 100% loss |
| `curl https://www.google.com` | – | ❌ tidak bisa |

Kesimpulan uji: Gateway Endpoint **hanya** membuka jalur ke S3 di region yang sama. Instance tetap tidak punya akses internet.

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Bucket + 2 objek | Dihapus dari EC2 private dengan `aws s3 rb --force` (lewat endpoint) |
| 2 | Kunci di ssh-agent | `ssh-add -D` |
| 3 | EC2 bastion + private | Terminated |
| 4 | VPC endpoint | Deleted |
| 5 | `bastion-sg`, `private-sg` | Deleted |
| 6 | Key pair `lab-014` + file `.pem` | Deleted |
| 7 | IAM role `lab014-ec2-s3-role` | Deleted |
| 8 | VPC `lab-014` (+ subnet, route table, IGW) | Deleted |

![lab-014-scrn-31](images/lab-014-scrn-31.png)
_Gambar 31. Cleanup: bucket dihapus dari EC2 private (aws s3 rb --force), keluar SSH, ssh-add -D._

![lab-014-scrn-32](images/lab-014-scrn-32.png)
_Gambar 32. Kedua instance shutting-down._

![lab-014-scrn-33](images/lab-014-scrn-33.png)
_Gambar 33. VPC endpoint dihapus._

![lab-014-scrn-34](images/lab-014-scrn-34.png)
_Gambar 34. bastion-sg dan private-sg dihapus (daftar perlu di-refresh)._

![lab-014-scrn-35](images/lab-014-scrn-35.png)
_Gambar 35. File lab-014.pem dihapus dari laptop._

![lab-014-scrn-36](images/lab-014-scrn-36.png)
_Gambar 36. Key pair lab-014 dihapus._

![lab-014-scrn-37](images/lab-014-scrn-37.png)
_Gambar 37. IAM role lab014-ec2-s3-role dihapus._

![lab-014-scrn-38](images/lab-014-scrn-38.png)
_Gambar 38. Kedua instance Terminated._

![lab-014-scrn-39](images/lab-014-scrn-39.png)
_Gambar 39. VPC lab-014 dihapus (+4 resource lain); tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Route `0.0.0.0/0 → IGW` belum ada di route table public | Langkah edit routes terlewat | Ditambahkan sebelum launch EC2 |
| Console menampilkan "No roles attached to instance profile" | Jeda sinkronisasi IAM setelah role baru dibuat | Diverifikasi via IMDS `iam/info` → Success |
| Route table belum dicentang di form endpoint | Terlewat | Centang route table Main milik subnet private |
| Route endpoint belum tampil di route table | Halaman belum di-refresh | Refresh → muncul `pl-6ca54005 → vpce-…` |
| `aws s3 ls` dijalankan di PowerShell laptop → NoCredentials | Salah jendela (bukan di dalam EC2) | SSH lagi ke private lalu jalankan di sana |
| `Remove-Item .pem` gagal | PowerShell masih di folder system32 | `cd` ke folder kerja dulu |
| Dialog hapus role tidak aktif | Mengetik "delete <nama>" | Ketik nama role saja |

## Kesimpulan

S3 Gateway Endpoint memungkinkan instance di private subnet mengakses S3 tanpa internet, tanpa NAT Gateway, dan tanpa biaya tambahan. Endpoint ini bekerja dengan menambahkan route ke prefix list S3 di route table. Uji sebelum dan sesudah membuktikan bahwa endpoint-lah yang membuka jalur ke S3, sementara akses internet tetap tertutup. Dengan IAM role, EC2 mendapat kredensial sementara tanpa perlu menyimpan access key di server.
