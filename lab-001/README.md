# Lab-001 — A Single EC2 Instance

Tingkat kesulitan: 1 · Tanggal: 26 November 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Menjalankan satu instance EC2 di public subnet yang bisa diakses dari internet lewat **SSH**.

## Diagram Arsitektur

![lab-001-arch-01](images/lab-001-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| EC2 instance | Server virtual di AWS | `lab-001`, t3.micro |
| AMI | Template sistem operasi | Amazon Linux 2023 (user `ec2-user`) |
| Key pair | Kunci publik di server + kunci privat `.pem` di laptop untuk login SSH | `lab-001` (RSA) |
| Security group | Firewall instance | `ssh-access`: TCP 22 dari 0.0.0.0/0 |
| Default VPC | Jaringan bawaan region yang sudah terhubung ke internet | 172.31.0.0/16 |

> Panduan dosen memakai Console lama (wizard bertahap, Amazon Linux 2). Lab ini memakai Console sekarang (satu halaman launch, Amazon Linux 2023). Konsepnya sama.

## Langkah-langkah

### 1. Buka EC2 di region Sydney

![lab-001-scrn-01](images/lab-001-scrn-01.png)
_Gambar 1. Console Home, region ap-southeast-2._

![lab-001-scrn-02](images/lab-001-scrn-02.png)
_Gambar 2. EC2 Dashboard sebelum lab: 0 instance, 0 key pair._

### 2. Launch instance

**EC2 → Launch instance**, isi:

| Bagian | Nilai |
| --- | --- |
| Name | `lab-001` |
| AMI | Amazon Linux 2023 (64-bit x86) |
| Instance type | t3.micro (Free tier eligible) |
| Key pair | Create new key pair → `lab-001`, RSA, `.pem` |
| Network | Default VPC, Auto-assign public IP **Enable** |
| Security group | Create → `ssh-access`, SSH TCP 22, Source **Anywhere (0.0.0.0/0)** |
| Storage | 8 GiB gp3 |

![lab-001-scrn-03](images/lab-001-scrn-03.png)
_Gambar 3. Nama dan AMI._

![lab-001-scrn-04](images/lab-001-scrn-04.png)
_Gambar 4. Detail AMI dan instance type t3.micro._

![lab-001-scrn-05](images/lab-001-scrn-05.png)
_Gambar 5. Membuat key pair `lab-001` (RSA, .pem)._

![lab-001-scrn-06](images/lab-001-scrn-06.png)
_Gambar 6. Key pair terpilih._

![lab-001-scrn-07](images/lab-001-scrn-07.png)
_Gambar 7. "My IP" terdeteksi sebagai IPv6 → diganti (lihat Kendala)._

![lab-001-scrn-08](images/lab-001-scrn-08.png)
_Gambar 8. Rule akhir: SSH dari 0.0.0.0/0._

![lab-001-scrn-09](images/lab-001-scrn-09.png)
_Gambar 9. Storage 8 GiB gp3._

![lab-001-scrn-10](images/lab-001-scrn-10.png)
_Gambar 10. Launch berhasil (i-05be0d108ebc73a53)._

![lab-001-scrn-11](images/lab-001-scrn-11.png)
_Gambar 11. Running, 3/3 checks passed. Public IP 32.237.89.21, private IP 172.31.47.17._

## Pengujian & Validasi (SSH dari Windows PowerShell)

```powershell
cd $HOME\Downloads
icacls .\lab-001.pem /inheritance:r
icacls .\lab-001.pem /grant:r "$($env:USERNAME):(R)"
ssh -i .\lab-001.pem ec2-user@32.237.89.21
```

`icacls` = pengganti `chmod 400` di Windows; SSH menolak kunci privat yang bisa dibaca user lain.

Di dalam server:

```bash
whoami                          # ec2-user
hostname                        # ip-172-31-47-17.ap-southeast-2.compute.internal
cat /etc/os-release | head -3   # Amazon Linux 2023
exit
```

![lab-001-scrn-12](images/lab-001-scrn-12.png)
_Gambar 12. File `lab-001.pem` di Downloads._

![lab-001-scrn-13](images/lab-001-scrn-13.png)
_Gambar 13. Membatasi izin file kunci dengan `icacls`._

![lab-001-scrn-14](images/lab-001-scrn-14.png)
_Gambar 14. SSH berhasil, banner Amazon Linux 2023._

![lab-001-scrn-15](images/lab-001-scrn-15.png)
_Gambar 15. Hasil `whoami`, `hostname`, `cat /etc/os-release`._

## Cleanup

| Urutan | Resource | Cara | Hasil |
| --- | --- | --- | --- |
| 1 | Instance `lab-001` | Instance state → Terminate | Terminated (EBS ikut terhapus) |
| 2 | Security group `ssh-access` | Security Groups → Actions → Delete | Deleted |
| 3 | Key pair `lab-001` | Key Pairs → Actions → Delete | Deleted |

Instance dihapus lebih dulu karena security group tidak bisa dihapus selama masih dipakai.

![lab-001-scrn-16](images/lab-001-scrn-16.png)
_Gambar 16. Terminating._

![lab-001-scrn-17](images/lab-001-scrn-17.png)
_Gambar 17. Terminated._

![lab-001-scrn-18](images/lab-001-scrn-18.png)
_Gambar 18. Security group `ssh-access` dihapus._

![lab-001-scrn-19](images/lab-001-scrn-19.png)
_Gambar 19. Key pair dihapus._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| "My IP" terdeteksi IPv6 | Laptop memakai IPv6, instance hanya punya IPv4 publik → SSH akan timeout | Source diganti 0.0.0.0/0 (sesuai panduan dosen); tetap aman karena login butuh `.pem` |
| `chmod 400` tidak ada di Windows | OS laptop Windows | Pakai `icacls` |
| Panduan memakai Amazon Linux 2 | Console sudah berubah | Pakai Amazon Linux 2023 |

## Kesimpulan

Server di cloud bisa dibuat dalam hitungan menit dan diakses aman lewat SSH jika: instance punya public IP, security group membuka port 22, dan pengguna memegang kunci privat yang cocok. Di akun pribadi, resource wajib dihapus manual setelah dipakai.
