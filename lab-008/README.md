# Lab-008 — Secure EC2 Auto Scaling + Load Balancing

Tingkat kesulitan: 2 · Tanggal: 10 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Versi **aman** dari [Lab-007](../lab-007): instance yang dibuat Auto Scaling Group ditempatkan di **private subnet** (tanpa IP publik), sehingga satu-satunya pintu masuk dari internet adalah **Application Load Balancer** di public subnet. Lalu lintas dikontrol oleh **dua security group** (`alb-sg` dan `web-sg`), dan instance private tetap bisa keluar ke internet (untuk `dnf install`) melalui **NAT Gateway** di masing-masing public subnet.

## Diagram Arsitektur

![lab-008-arch-01](images/lab-008-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Public subnet | Subnet yang route table-nya punya `0.0.0.0/0 → Internet Gateway` | `pub-a`, `pub-b` (ALB + NAT Gateway) |
| Private subnet | Subnet tanpa route langsung ke IGW; instance tidak punya IP publik | `pri-a`, `pri-b` (instance ASG) |
| NAT Gateway | Gateway terkelola di public subnet yang mengizinkan instance private **keluar** ke internet, tetapi menolak koneksi **masuk** | `nat-a` (pub-a), `nat-b` (pub-b), masing-masing dengan Elastic IP |
| Route table per AZ | Setiap private subnet memakai NAT di AZ-nya sendiri | `rt-pri-a → nat-a`, `rt-pri-b → nat-b` |
| Security group chaining | Source sebuah rule berupa **security group lain**, bukan alamat IP | `web-sg`: HTTP 80 hanya dari `alb-sg` |
| ELB health check di ASG | ASG mengganti instance yang gagal health check ALB, bukan hanya yang mati di level EC2 | Health check type **EC2, ELB** |

## Rancangan Jaringan

| Subnet | AZ | CIDR | Route table | Isi |
| --- | --- | --- | --- | --- |
| pub-a | ap-southeast-2a | 192.168.10.0/24 | main → IGW | nat-a, node ALB |
| pri-a | ap-southeast-2a | 192.168.20.0/24 | rt-pri-a → nat-a | instance ASG |
| pub-b | ap-southeast-2b | 192.168.30.0/24 | main → IGW | nat-b, node ALB |
| pri-b | ap-southeast-2b | 192.168.40.0/24 | rt-pri-b → nat-b | instance ASG |

Urutan pengerjaan diatur supaya resource berbayar per jam (NAT Gateway, ALB) dibuat **terakhir**: jaringan → security group → launch template → target group → NAT → route table private → ALB → ASG.

## Langkah-langkah

### Step 1 — VPC, empat subnet, Internet Gateway

| Resource | ID |
| --- | --- |
| VPC `lab-008` (192.168.0.0/16) | vpc-0c6a3b2864bb11593 |
| pub-a / pri-a / pub-b / pri-b | subnet-0dd9404197736127f / subnet-0f18497a86f6fd75b / subnet-0c320f4506ff3a133 / subnet-0cf0f67ac00d7978b |
| Internet Gateway `lab-008` | igw-063823c00e59cdfa9 |

![lab-008-scrn-01](images/lab-008-scrn-01.png)
_Gambar 1. Form Create VPC lab-008._

![lab-008-scrn-02](images/lab-008-scrn-02.png)
_Gambar 2. VPC lab-008 dibuat; main route table rtb-05779436636d9e5dd._

![lab-008-scrn-03](images/lab-008-scrn-03.png)
_Gambar 3. Subnet pub-a (2a, 192.168.10.0/24)._

![lab-008-scrn-04](images/lab-008-scrn-04.png)
_Gambar 4. Subnet pri-a (2a, 192.168.20.0/24)._

![lab-008-scrn-05](images/lab-008-scrn-05.png)
_Gambar 5. Subnet pub-b (2b, 192.168.30.0/24)._

![lab-008-scrn-06](images/lab-008-scrn-06.png)
_Gambar 6. Subnet pri-b (2b, 192.168.40.0/24)._

![lab-008-scrn-07](images/lab-008-scrn-07.png)
_Gambar 7. Empat subnet berhasil dibuat dalam satu langkah._

![lab-008-scrn-08](images/lab-008-scrn-08.png)
_Gambar 8. IGW lab-008 Attached._

Auto-assign public IP **tidak** diaktifkan: public subnet tidak berisi instance, dan private subnet memang tidak boleh memberi IP publik.

### Step 2 — Main route table = route table publik

![lab-008-scrn-09](images/lab-008-scrn-09.png)
_Gambar 9. Main route table: 0.0.0.0/0 → igw-063823c00e59cdfa9._

![lab-008-scrn-10](images/lab-008-scrn-10.png)
_Gambar 10. Hanya pub-a dan pub-b yang di-associate eksplisit; pri-a dan pri-b sementara masih ikut main route table secara implisit (diperbaiki di Step 6)._

### Step 3 — Dua security group

| SG | ID | Inbound |
| --- | --- | --- |
| `alb-sg` | sg-0e453e68faf6db4e2 | HTTP 80 dari `0.0.0.0/0` |
| `web-sg` | sg-087bb842e206205f5 | HTTP 80 **hanya dari `alb-sg`** |

![lab-008-scrn-11](images/lab-008-scrn-11.png)
_Gambar 11. alb-sg: HTTP dari internet._

![lab-008-scrn-12](images/lab-008-scrn-12.png)
_Gambar 12. web-sg: source rule berupa sg-0e453e68faf6db4e2 (alb-sg)._

### Step 4 — Launch template dan target group

Launch template `lab-008` (lt-0dc878526e334e1e3): Amazon Linux 2023, t3.micro, SG **web-sg**, subnet tidak disertakan, user data [files/user-data.sh](files/user-data.sh). **Tanpa key pair** — instance private tanpa bastion dan `web-sg` tidak membuka SSH, sehingga key pair tidak berguna.

![lab-008-scrn-13](images/lab-008-scrn-13.png)
_Gambar 13. AMI Amazon Linux 2023._

![lab-008-scrn-14](images/lab-008-scrn-14.png)
_Gambar 14. Instance type t3.micro._

![lab-008-scrn-15](images/lab-008-scrn-15.png)
_Gambar 15. Network settings: SG web-sg, subnet tidak disertakan._

![lab-008-scrn-16](images/lab-008-scrn-16.png)
_Gambar 16. User data: dnf install httpd stress-ng._

![lab-008-scrn-17](images/lab-008-scrn-17.png)
_Gambar 17. Launch template lab-008 dibuat._

![lab-008-scrn-18](images/lab-008-scrn-18.png)
_Gambar 18. Target group lab-008-tg (HTTP:80, VPC lab-008) dibuat kosong._

### Step 5 — Dua NAT Gateway (Zonal, Public)

| NAT | ID | Subnet | Elastic IP | Private IP |
| --- | --- | --- | --- | --- |
| nat-a | nat-0fe88b3d815008234 | pub-a | 3.106.66.230 | 192.168.10.201 |
| nat-b | nat-0b9240a9de46e53c4 | pub-b | 3.104.102.154 | 192.168.30.226 |

![lab-008-scrn-19](images/lab-008-scrn-19.png)
_Gambar 19. nat-a dibuat di pub-a (Pending)._

![lab-008-scrn-20](images/lab-008-scrn-20.png)
_Gambar 20. nat-b dibuat di pub-b (Pending)._

![lab-008-scrn-21](images/lab-008-scrn-21.png)
_Gambar 21. Kedua NAT Gateway Available (Zonal) dengan Elastic IP masing-masing._

### Step 6 — Route table private per AZ

![lab-008-scrn-22](images/lab-008-scrn-22.png)
_Gambar 22. rt-pri-a (rtb-057aa8c3effcb3c86): 0.0.0.0/0 → nat-a._

![lab-008-scrn-23](images/lab-008-scrn-23.png)
_Gambar 23. rt-pri-a di-associate dengan pri-a._

![lab-008-scrn-24](images/lab-008-scrn-24.png)
_Gambar 24. rt-pri-b (rtb-0da9f708119d39fe8): 0.0.0.0/0 → nat-b._

![lab-008-scrn-25](images/lab-008-scrn-25.png)
_Gambar 25. rt-pri-b di-associate dengan pri-b._

### Step 7 — Application Load Balancer di public subnet

![lab-008-scrn-26](images/lab-008-scrn-26.png)
_Gambar 26. Network mapping ALB: pub-a dan pub-b (route table ke IGW ✓)._

![lab-008-scrn-27](images/lab-008-scrn-27.png)
_Gambar 27. Security group ALB: alb-sg._

![lab-008-scrn-28](images/lab-008-scrn-28.png)
_Gambar 28. Listener HTTP:80 → lab-008-tg._

![lab-008-scrn-29](images/lab-008-scrn-29.png)
_Gambar 29. lab-008-alb dibuat; DNS lab-008-alb-663385028.ap-southeast-2.elb.amazonaws.com._

### Step 8 — Auto Scaling Group di private subnet (langsung tersambung ke ALB)

| Step wizard | Pengaturan |
| --- | --- |
| 1 | `lab-008`, template lab-008 Default (1) |
| 2 | VPC lab-008, **pri-a + pri-b** |
| 3 | Attach to existing load balancer → **lab-008-tg**; ✅ ELB health checks; grace 300 detik |
| 4 | Desired 1 · Min 1 · Max 2 · Target tracking CPU 75 |
| 6 | `Name = lab-008-asg` |

![lab-008-scrn-30](images/lab-008-scrn-30.png)
_Gambar 30. Step 1: launch template lab-008, key pair –, SG web-sg._

![lab-008-scrn-31](images/lab-008-scrn-31.png)
_Gambar 31. Step 3: Turn on Elastic Load Balancing health checks._

![lab-008-scrn-32](images/lab-008-scrn-32.png)
_Gambar 32. Step 4: 1/1/2, target tracking CPU 75._

![lab-008-scrn-33](images/lab-008-scrn-33.png)
_Gambar 33. Step 6: tag (diisi Name = lab-008-asg)._

![lab-008-scrn-34](images/lab-008-scrn-34.png)
_Gambar 34. Review: subnet pri-a (192.168.20.0/24) dan pri-b (192.168.40.0/24)._

![lab-008-scrn-35](images/lab-008-scrn-35.png)
_Gambar 35. Review: lab-008-alb / lab-008-tg, health check EC2 + ELB._

![lab-008-scrn-36](images/lab-008-scrn-36.png)
_Gambar 36. Review: tag Name = lab-008-asg._

![lab-008-scrn-37](images/lab-008-scrn-37.png)
_Gambar 37. ASG lab-008 dibuat (Updating capacity)._

## Pengujian & Validasi

![lab-008-scrn-38](images/lab-008-scrn-38.png)
_Gambar 38. Instance lab-008-asg Running, 3/3 checks passed, ap-southeast-2b — kolom Public IPv4 kosong._

![lab-008-scrn-39](images/lab-008-scrn-39.png)
_Gambar 39. Detail: Public IPv4 –, private 192.168.40.120, subnet pri-b._

![lab-008-scrn-40](images/lab-008-scrn-40.png)
_Gambar 40. lab-008-tg: target i-0658deb851d5843bd Healthy, load balancer lab-008-alb._

![lab-008-scrn-41](images/lab-008-scrn-41.png)
_Gambar 41. DNS ALB → "This is INSTANCE ip-192-168-40-120" — instance private dilayani lewat ALB._

| Uji | Hasil | Arti |
| --- | --- | --- |
| Instance tanpa IP publik | ✅ Public IPv4 = – | Tidak bisa diakses langsung dari internet |
| Web server terpasang | ✅ halaman tampil | `dnf install httpd` berhasil lewat **NAT Gateway** |
| Target group Healthy | ✅ 1 Healthy | ALB bisa menjangkau instance karena web-sg menerima dari alb-sg |
| Akses via DNS ALB | ✅ hostname ip-192-168-40-120 | Satu-satunya jalur masuk adalah ALB |

Alur lalu lintas:
- **Masuk**: Internet → IGW → ALB (pub-a/pub-b, alb-sg) → instance (pri-b, web-sg).
- **Keluar**: instance (pri-b) → rt-pri-b → nat-b (pub-b) → IGW → internet.

Challenge dosen (1 NAT Gateway + ASG 2 instance) tidak dikerjakan; idenya: arahkan rt-pri-b ke nat-a, hapus nat-b, ubah desired/min ASG menjadi 2 — lebih hemat tetapi NAT menjadi *single point of failure*.

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Load balancer `lab-008-alb` | Deleted |
| 2 | Auto Scaling group `lab-008` | Deleted → instance Terminated |
| 3 | NAT gateway nat-a, nat-b | Deleted |
| 4 | Elastic IP 3.106.66.230, 3.104.102.154 | Released (setelah NAT Deleted) |
| 5 | Target group `lab-008-tg` | Deleted |
| 6 | Launch template `lab-008` | Deleted |
| 7 | CloudWatch alarms | 0 |
| 8 | Security group `web-sg`, lalu `alb-sg` | Deleted |
| 9 | VPC `lab-008` (+ 4 subnet, rt-pri-a, rt-pri-b, IGW, dll.) | Deleted ("lab-008 and 7 other resources") |

![lab-008-scrn-42](images/lab-008-scrn-42.png)
_Gambar 42. ALB dihapus._

![lab-008-scrn-43](images/lab-008-scrn-43.png)
_Gambar 43. ASG Deleting._

![lab-008-scrn-44](images/lab-008-scrn-44.png)
_Gambar 44. nat-a dan nat-b Deleting._

![lab-008-scrn-45](images/lab-008-scrn-45.png)
_Gambar 45. Release EIP gagal "Cannot be released with association IDs" karena NAT masih Deleting (lihat Kendala)._

![lab-008-scrn-46](images/lab-008-scrn-46.png)
_Gambar 46. Kedua NAT Gateway Deleted._

![lab-008-scrn-47](images/lab-008-scrn-47.png)
_Gambar 47. Kedua Elastic IP released; daftar kosong._

![lab-008-scrn-48](images/lab-008-scrn-48.png)
_Gambar 48. Instance lab-008-asg Terminated._

![lab-008-scrn-49](images/lab-008-scrn-49.png)
_Gambar 49. Target group dihapus._

![lab-008-scrn-50](images/lab-008-scrn-50.png)
_Gambar 50. Launch template dihapus._

![lab-008-scrn-51](images/lab-008-scrn-51.png)
_Gambar 51. CloudWatch Alarms (0)._

![lab-008-scrn-52](images/lab-008-scrn-52.png)
_Gambar 52. web-sg dihapus._

![lab-008-scrn-53](images/lab-008-scrn-53.png)
_Gambar 53. alb-sg dihapus ("Successfully deleted 2 security groups"; daftar perlu di-refresh)._

![lab-008-scrn-54](images/lab-008-scrn-54.png)
_Gambar 54. VPC lab-008 dihapus; tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Form Create security group otomatis memilih VPC default | Form dibuka dari menu EC2, bukan dari halaman VPC | Ganti dropdown VPC ke lab-008 sebelum Create |
| pri-a/pri-b sempat ikut main route table (ke IGW) | Subnet tanpa explicit association otomatis memakai main route table | Buat rt-pri-a / rt-pri-b dan associate eksplisit |
| Release Elastic IP: "Cannot be released with association IDs" | NAT Gateway masih *Deleting* | Tunggu sampai NAT *Deleted*, lalu release |
| alb-sg/web-sg masih tampil setelah dihapus | Daftar console belum di-refresh | Klik 🔄 |
| User data panduan memakai yum/amazon-linux-extras/epel | AMI lama (Amazon Linux 2) | Amazon Linux 2023 + `dnf` |

## Kesimpulan

Dengan memisahkan **public subnet** (ALB, NAT Gateway) dan **private subnet** (web server), permukaan serangan aplikasi menjadi sangat kecil: instance tidak punya IP publik dan hanya menerima HTTP dari security group ALB. NAT Gateway di setiap AZ tetap memberi akses keluar untuk instalasi paket tanpa membuka akses masuk, dan karena ada satu NAT per AZ, kegagalan satu AZ tidak memutus AZ lain. Auto Scaling dengan ELB health check melengkapi desain ini sehingga aplikasi web **aman, elastis, dan highly available** — pola arsitektur web tiga lapis yang umum dipakai di produksi.
