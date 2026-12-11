# AWS Cloud Labs

Dokumentasi praktik **18 lab AWS** (mata kuliah Sistem Komputasi Awan / PDS 2026), dikerjakan langsung di akun AWS pribadi.
Setiap lab berisi: tujuan, diagram arsitektur, langkah-langkah dengan screenshot, pengujian, dan langkah pembersihan (*cleanup*) supaya tidak ada biaya tersisa.

**Penulis:** Bram Modestus Naibaho (NIM 43324002) — D3 Teknologi Komputer, Institut Teknologi Del
**Referensi soal:** repositori AWS-Labs_PDS-2026 dari dosen

## Daftar Lab

| No | Lab | Layanan utama | Status |
| --- | --- | --- | --- |
| 000 | [Pembuatan & pengamanan akun AWS](lab-000-account-setup) | AWS Account, Free plan, MFA | ✅ |
| 001 | [A Single EC2 Instance](lab-001) | EC2, Security Group, Key Pair | ✅ |
| 002 | [EC2 di Private Subnet + Bastion Host](lab-002) | VPC, Subnet, Internet Gateway, Route Table | ✅ |
| 003 | [Private Subnet + Bastion Host + NAT Gateway](lab-003) | NAT Gateway, Elastic IP | ✅ |
| 004 | [Private Subnet + Bastion Host + NAT Instance](lab-004) | NAT Instance | ✅ |
| 005 | [HTTP Load Balancer](lab-005) | Application Load Balancer | ✅ |
| 006 | [Simple EC2 Auto Scaling](lab-006) | Auto Scaling, Launch Template, CloudWatch | ✅ |
| 007 | [Auto Scaling + Load Balancing](lab-007) | Auto Scaling, ALB | ✅ |
| 008 | [Secure Auto Scaling + Load Balancing](lab-008) | Private Subnet, NAT Gateway, Security Group | ✅ |
| 009 | [Standalone RDS MySQL](lab-009) | RDS MySQL, phpMyAdmin | ✅ |
| 010 | [RDS dengan Standby (Multi-AZ)](lab-010) | RDS Multi-AZ, failover | ⏸️ |
| 011 | [RDS dengan Read Replica](lab-011) | RDS Read Replica | ⏸️ |
| 012 | [Simple DynamoDB](lab-012) | DynamoDB | ✅ |
| 013 | [S3 Bucket via AWS CLI](lab-013) | S3, AWS CLI, IAM Access Key | ✅ |
| 014 | [S3 via Gateway Endpoint](lab-014) | S3, VPC Endpoint | ✅ |
| 015 | [S3 + Resource-based Policy](lab-015) | S3 Bucket Policy | ✅ |
| 016 | [Memindahkan EBS Volume antar EC2](lab-016) | EBS | ✅ |
| 017 | [Snapshot EBS Volume](lab-017) | EBS Snapshot | ✅ |
| 018 | [NFS File System via EFS](lab-018) | EFS | ✅ |

Keterangan status: ⬜ belum · 🟨 sedang dikerjakan · ✅ selesai · ⏸️ ditunda (fitur RDS Multi-AZ / Read Replica tidak tersedia di AWS Free plan; akan dikerjakan bila akun di-upgrade ke Paid plan)

## Aturan Kerja

1. Semua lab dikerjakan di region **Asia Pacific (Sydney) `ap-southeast-2`**.
2. Login dengan MFA aktif; akun memakai **Free plan** (lihat [lab-000](lab-000-account-setup)).
3. Setiap lab selesai: **cleanup** resource, isi README lab, lalu `git commit` dan `git push`.
4. File rahasia (`*.pem`, access key, password) **tidak pernah** di-commit (lihat `.gitignore`).

## Struktur Folder

```
lab-XXX/
├── README.md      # dokumentasi lab
├── images/        # screenshot (lab-XXX-scrn-NN.png) dan diagram (lab-XXX-arch-NN.png)
└── files/         # script atau policy pendukung (jika ada)
```
