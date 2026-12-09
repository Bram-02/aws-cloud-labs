# Lab-004 — Private Subnet + Bastion Host + NAT Instance

Tingkat kesulitan: 1 · Tanggal: 9 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Sama seperti Lab-003 (instance private bisa keluar ke internet), tetapi memakai **NAT instance** — sebuah EC2 biasa di subnet public yang dijadikan router NAT — sebagai pengganti NAT Gateway. Instance yang sama juga dipakai sebagai bastion.

## Diagram Arsitektur

![lab-004-arch-01](images/lab-004-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| | NAT Gateway (Lab-003) | NAT Instance (Lab-004) |
| --- | --- | --- |
| Bentuk | Layanan terkelola AWS | EC2 biasa (t3.micro) yang kita konfigurasi |
| Biaya | Per jam + per GB (tidak gratis) | Biaya EC2 biasa (free tier) |
| Konfigurasi | Klik di console | `ip_forward` + `iptables MASQUERADE` di Linux |
| Source/destination check | Tidak relevan | **Harus dimatikan** |
| Target route `0.0.0.0/0` di subnet private | `nat-…` | Instance / ENI NAT instance |
| Ketersediaan | Dikelola AWS | Tanggung jawab kita (single point of failure) |

**Source/destination check**: secara default EC2 hanya menerima/mengirim paket yang alamat asal atau tujuannya adalah dirinya sendiri. NAT instance meneruskan paket milik instance lain, jadi cek ini harus di-**Stop**.

**MASQUERADE**: aturan iptables yang mengganti IP asal paket (192.168.200.x) menjadi IP NAT instance saat keluar, lalu mengembalikan balasannya ke instance asal.

## Langkah-langkah

### Step 1 — Jaringan (seperti Lab-002, nama `lab-004`)

![lab-004-scrn-01](images/lab-004-scrn-01.png)
_Gambar 1. Form Create VPC lab-004 (192.168.0.0/16)._

![lab-004-scrn-02](images/lab-004-scrn-02.png)
_Gambar 2. VPC lab-004 (vpc-02a60efdb69307f68) dibuat._

![lab-004-scrn-03](images/lab-004-scrn-03.png)
_Gambar 3. Membuat Internet Gateway lab-004._

![lab-004-scrn-04](images/lab-004-scrn-04.png)
_Gambar 4. Attach IGW ke VPC lab-004._

![lab-004-scrn-05](images/lab-004-scrn-05.png)
_Gambar 5. IGW igw-07309afbb5c1cd181 Attached._

![lab-004-scrn-06](images/lab-004-scrn-06.png)
_Gambar 6. Form subnet public 192.168.100.0/24, AZ ap-southeast-2b._

![lab-004-scrn-07](images/lab-004-scrn-07.png)
_Gambar 7. Subnet public (subnet-0e0b5a661d62ae64b) dibuat._

![lab-004-scrn-08](images/lab-004-scrn-08.png)
_Gambar 8. Auto-assign public IPv4 diaktifkan._

![lab-004-scrn-09](images/lab-004-scrn-09.png)
_Gambar 9. Route table public (rtb-0c17af1105c3a2210): 0.0.0.0/0 → IGW._

![lab-004-scrn-10](images/lab-004-scrn-10.png)
_Gambar 10. Route table public di-associate ke subnet public._

![lab-004-scrn-11](images/lab-004-scrn-11.png)
_Gambar 11. Form subnet private 192.168.200.0/24, AZ ap-southeast-2b._

![lab-004-scrn-12](images/lab-004-scrn-12.png)
_Gambar 12. Subnet private (subnet-095c7104be74141a9) dibuat._

### Step 2 — Launch NAT instance (`lab-004-nat`)

Panduan meminta AMI NAT dari Community AMIs (`amzn-ami-vpc-nat`). AMI tersebut berbasis Amazon Linux 1 yang sudah tidak didukung, jadi dipakai **Amazon Linux 2023** lalu NAT diaktifkan manual (sesuai dokumentasi AWS terbaru).

| Bagian | Nilai |
| --- | --- |
| Name | `lab-004-nat` |
| AMI / type | Amazon Linux 2023, t3.micro |
| Key pair | `lab-004` (baru) |
| Network | VPC lab-004, subnet `public`, public IP **Enable** |
| Security group `nat-sg` | SSH 22 dari 0.0.0.0/0 · HTTP 80, HTTPS 443, All ICMP dari 192.168.200.0/24 |

Rule HTTP/HTTPS/ICMP diperlukan karena paket dari subnet private **masuk dulu** ke NAT instance sebelum diteruskan ke internet.

![lab-004-scrn-13](images/lab-004-scrn-13.png)
_Gambar 13. Name lab-004-nat, AMI Amazon Linux 2023._

![lab-004-scrn-14](images/lab-004-scrn-14.png)
_Gambar 14. Key pair lab-004; VPC lab-004, subnet public, public IP Enable, SG nat-sg._

![lab-004-scrn-15](images/lab-004-scrn-15.png)
_Gambar 15. Rule SSH (0.0.0.0/0) dan HTTP (192.168.200.0/24)._

![lab-004-scrn-16](images/lab-004-scrn-16.png)
_Gambar 16. Rule HTTP, HTTPS, ICMP dari 192.168.200.0/24 (rule HTTPS ternyata berisi spasi di akhir CIDR)._

![lab-004-scrn-17](images/lab-004-scrn-17.png)
_Gambar 17. Launch gagal: "CIDR block 192.168.200.0/24 is malformed" (lihat Kendala)._

![lab-004-scrn-18](images/lab-004-scrn-18.png)
_Gambar 18. Launch ulang berhasil (i-0fc37ba0dca9d7b8f)._

![lab-004-scrn-19](images/lab-004-scrn-19.png)
_Gambar 19. Instance ternyata memakai SG `default` → harus diganti._

![lab-004-scrn-20](images/lab-004-scrn-20.png)
_Gambar 20. Memperbaiki inbound rules nat-sg._

![lab-004-scrn-21](images/lab-004-scrn-21.png)
_Gambar 21. nat-sg berisi 4 inbound rules._

![lab-004-scrn-22](images/lab-004-scrn-22.png)
_Gambar 22. SG instance diganti ke nat-sg (Actions → Security → Change security groups)._

#### Matikan source/destination check

**Actions → Networking → Change source/destination check → Stop → Save**.

![lab-004-scrn-23](images/lab-004-scrn-23.png)
_Gambar 23. Source/destination checking: Stop._

![lab-004-scrn-24](images/lab-004-scrn-24.png)
_Gambar 24. "Disabled source / destination checking"; NAT: public 16.178.180.187, private 192.168.100.131._

### Step 1 (lanjutan) — Launch instance private (`lab-004-private`)

Subnet `private`, public IP **Disable**, key pair `lab-004`, SG `private-sg`: SSH 22 dari 192.168.100.0/24.

![lab-004-scrn-25](images/lab-004-scrn-25.png)
_Gambar 25. Network settings instance private._

![lab-004-scrn-26](images/lab-004-scrn-26.png)
_Gambar 26. Instance private di-launch (i-0e702369b86e4a947)._

![lab-004-scrn-27](images/lab-004-scrn-27.png)
_Gambar 27. Kedua instance Running, 3/3 checks passed._

![lab-004-scrn-28](images/lab-004-scrn-28.png)
_Gambar 28. Instance private: tanpa public IP, private 192.168.200.104._

### Konfigurasi software NAT di `lab-004-nat`

```powershell
# PowerShell (Run as administrator)
Start-Service ssh-agent
cd $HOME\Downloads
icacls .\lab-004.pem /inheritance:r
icacls .\lab-004.pem /grant:r "$($env:USERNAME):(R)"
ssh-add .\lab-004.pem
ssh -A ec2-user@16.178.180.187
```

```bash
sudo dnf install -y iptables-services
sudo systemctl enable --now iptables
echo "net.ipv4.ip_forward=1" | sudo tee /etc/sysctl.d/custom-ip-forwarding.conf
sudo sysctl -p /etc/sysctl.d/custom-ip-forwarding.conf
IFACE=$(ip route show default | awk '{print $5}'); echo $IFACE   # ens5
sudo iptables -t nat -A POSTROUTING -o $IFACE -j MASQUERADE
sudo iptables -F FORWARD
sudo service iptables save
sudo iptables -t nat -L POSTROUTING -n -v
```

![lab-004-scrn-29](images/lab-004-scrn-29.png)
_Gambar 29. SSH ke NAT instance dan instalasi iptables-services._

![lab-004-scrn-30](images/lab-004-scrn-30.png)
_Gambar 30. ip_forward = 1, interface ens5, rule MASQUERADE tersimpan._

#### Uji SEBELUM route

```bash
ssh 192.168.200.104          # dari NAT instance (agent forwarding)
curl -m 10 www.google.com
```

![lab-004-scrn-31](images/lab-004-scrn-31.png)
_Gambar 31. Sebelum route: `Connection timed out after 10000 milliseconds`._

### Step 3 — Route table `private` → NAT instance

**Route tables → Create** `private` (VPC lab-004) → **Edit routes**: `0.0.0.0/0` → Target **Instance** → `lab-004-nat`. Console menyimpannya sebagai ENI milik NAT instance (`eni-0541ef56fa4ad7e28`).

![lab-004-scrn-32](images/lab-004-scrn-32.png)
_Gambar 32. Route table private (rtb-072b8b280751a0482): 0.0.0.0/0 → eni-0541ef56fa4ad7e28 (NAT instance)._

### Step 4 — Associate ke subnet private

![lab-004-scrn-33](images/lab-004-scrn-33.png)
_Gambar 33. Route table private di-associate ke subnet private._

## Pengujian & Validasi (SESUDAH route)

```bash
# di instance private
curl -I www.google.com               # HTTP/1.1 200 OK
ping -c 3 8.8.8.8                    # 0% packet loss
curl https://checkip.amazonaws.com   # 16.178.180.187 = public IP NAT instance
exit
# di NAT instance
sudo iptables -t nat -L POSTROUTING -n -v   # counter MASQUERADE naik
```

![lab-004-scrn-34](images/lab-004-scrn-34.png)
_Gambar 34. Sesudah route: 200 OK, ping 0% loss, IP keluar 16.178.180.187; counter MASQUERADE naik dari 1 paket/76 B menjadi 60 paket/4296 B._

| Uji dari instance private | Sebelum route | Sesudah route |
| --- | --- | --- |
| `curl www.google.com` | ❌ timeout | ✅ HTTP/1.1 200 OK |
| `ping 8.8.8.8` | — | ✅ 0% packet loss |
| IP publik saat keluar | — | 16.178.180.187 (public IP NAT instance) |
| Counter MASQUERADE di NAT | 1 paket / 76 B | 60 paket / 4296 B |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 0 | Kunci di laptop (`ssh-add -D`, hapus `lab-004.pem`) | Dihapus |
| 1 | Instance `lab-004-nat`, `lab-004-private` | Terminated |
| 2 | Security group `nat-sg`, `private-sg` | Deleted |
| 3 | Key pair `lab-004` | Deleted |
| 4 | VPC `lab-004` (+ 2 subnet, 2 route table, IGW) | Deleted ("lab-004 and 5 other resources") |

Tidak ada NAT Gateway maupun Elastic IP di lab ini, jadi tidak ada biaya per jam yang tersisa.

![lab-004-scrn-35](images/lab-004-scrn-35.png)
_Gambar 35. Terminate kedua instance._

![lab-004-scrn-36](images/lab-004-scrn-36.png)
_Gambar 36. nat-sg dan private-sg terhapus; tersisa SG default._

![lab-004-scrn-37](images/lab-004-scrn-37.png)
_Gambar 37. Key pair lab-004 dihapus._

![lab-004-scrn-38](images/lab-004-scrn-38.png)
_Gambar 38. VPC lab-004 dan 5 resource terkait dihapus; tersisa default VPC._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| AMI NAT di Community AMIs sudah usang | `amzn-ami-vpc-nat` berbasis Amazon Linux 1 (EOL) | Pakai Amazon Linux 2023 + konfigurasi `ip_forward` dan `iptables MASQUERADE` manual |
| Launch gagal: "CIDR block 192.168.200.0/24 is malformed" | Ada spasi di akhir CIDR rule HTTPS | Perbaiki rule di Security Groups → nat-sg → Edit inbound rules (ketik tanpa spasi) |
| Setelah launch ulang, instance memakai SG `default` | Saat retry, SG tidak ikut terpilih | Actions → Security → Change security groups: hapus default, tambah nat-sg |

## Kesimpulan

NAT instance adalah EC2 biasa yang dijadikan router: Linux diizinkan meneruskan paket (`ip_forward=1`), lalu `iptables MASQUERADE` menerjemahkan IP private menjadi IP NAT instance. Dua hal yang wajib di sisi AWS: **source/destination check dimatikan**, dan route `0.0.0.0/0` subnet private diarahkan ke **instance NAT**. Hasilnya sama seperti NAT Gateway (instance private bisa keluar, tetap tak bisa dimasuki), dengan biaya jauh lebih murah, tetapi kita sendiri yang bertanggung jawab atas konfigurasi, keamanan, dan ketersediaannya.
