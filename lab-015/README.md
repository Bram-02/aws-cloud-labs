# Lab-015 — An S3 Bucket Accessed via AWS CLI + Resource Policy

Tingkat kesulitan: 1 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Mengulang Lab-013 (bucket S3 diakses dari laptop memakai AWS CLI), lalu menambahkan **resource-based policy** (bucket policy) yang **menolak semua akses ke bucket kecuali permintaan datang dari IP publik laptop**. Setelah itu dibuktikan bahwa akses dari IP lain ditolak, dan bucket yang terkunci bisa dibuka kembali.

## Diagram Arsitektur

![lab-015-arch-01](images/lab-015-arch-01.png)
_Gambar arsitektur dibuat sendiri sesuai hasil pengerjaan lab._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Identity-based policy | Policy yang menempel pada identitas (user/role) | `AmazonS3FullAccess` pada `lab015-user` |
| Resource-based policy (bucket policy) | Policy yang menempel pada resource; menentukan siapa boleh/tidak boleh mengakses resource itu | Bucket policy pada `lab015-bram-43324002` |
| Explicit Deny | Pernyataan `"Effect": "Deny"`; **selalu menang** atas Allow mana pun | Deny `s3:*` bila IP bukan IP laptop |
| `aws:SourceIp` + `NotIpAddress` | Condition key berisi IP publik pengirim request | `140.213.29.245/32` |
| `Principal: "*"` | Berlaku untuk semua principal, termasuk role konsole | Ikut memblokir `AccountFullAccessRole` |
| Root access management | Fitur IAM untuk menjalankan aksi khusus root (privileged action) | Menghapus bucket policy yang mengunci bucket |

## Perbaikan terhadap `policy.json` dari panduan

File asli dosen disimpan sebagai [`files/policy-dosen.json`](files/policy-dosen.json); versi yang dipakai ada di [`files/policy.json`](files/policy.json).

| Bagian | Panduan | Dipakai | Alasan |
| --- | --- | --- | --- |
| `Version` | `"2026-03-18"` | `"2012-10-17"` | AWS hanya menerima versi bahasa policy `2012-10-17` (atau `2008-10-17`); tanggal lain → *MalformedPolicy* |
| `Resource` | hanya `arn:aws:s3:::lab015-bucket` | bucket **dan** `bucket/*` | Tanpa `/*`, operasi objek (`GetObject`, `PutObject`) tidak ikut ter-Deny |
| Nama bucket | `lab015-bucket` | `lab015-bram-43324002` | Nama bucket unik global |

## Langkah-langkah

### Step 1 — Bucket S3 (ulangi Lab-013)

Bucket `lab015-bram-43324002` dibuat di Sydney dengan setting default: General purpose, ACLs disabled, Block all public access aktif, enkripsi SSE-S3. Block Public Access tidak menghalangi lab ini karena policy yang dipasang berisi **Deny**, bukan izin publik.

![lab-015-scrn-01](images/lab-015-scrn-01.png)
_Gambar 1. Create bucket: region Sydney, General purpose, nama lab015-bram-43324002, ACLs disabled._

![lab-015-scrn-02](images/lab-015-scrn-02.png)
_Gambar 2. Block all public access aktif, versioning disable._

![lab-015-scrn-03](images/lab-015-scrn-03.png)
_Gambar 3. Enkripsi SSE-S3, storage class Standard._

![lab-015-scrn-04](images/lab-015-scrn-04.png)
_Gambar 4. Bucket lab015-bram-43324002 berhasil dibuat (Objects 0)._

### Step 2 — IAM user, access key, dan profil CLI

Seperti Lab-013, access key tidak dibuat untuk akun utama. Dibuat IAM user **`lab015-user`** (tanpa akses console, policy `AmazonS3FullAccess`) dan access key untuk CLI. File CSV disimpan di folder kerja di luar repo dan dihapus saat cleanup. Tawaran AWS CLI untuk mengonfigurasi *AWS skills / MCP server* agen AI tidak dipilih.

```powershell
cd "$HOME\Downloads\aws pak panda"
mkdir lab015-kerja
Move-Item "$HOME\Downloads\lab015-user_accessKeys.csv" .\lab015-kerja\
cd lab015-kerja
"Halo dari Lab-015 - Bram 43324002" | Out-File -Encoding utf8 file1.txt
"File kedua Lab-015" | Out-File -Encoding utf8 file2.txt
aws configure --profile lab015      # key, secret, ap-southeast-2, json
```

![lab-015-scrn-05](images/lab-015-scrn-05.png)
_Gambar 5. IAM user lab015-user berhasil dibuat._

![lab-015-scrn-06](images/lab-015-scrn-06.png)
_Gambar 6. Membuat access key untuk CLI (langkah description tag); halaman secret tidak di-screenshot._

### Step 3 — Uji akses sebelum ada policy + cek IP publik

```powershell
aws sts get-caller-identity --profile lab015
aws s3 cp file1.txt s3://lab015-bram-43324002/ --profile lab015
aws s3 ls s3://lab015-bram-43324002/ --profile lab015
(Invoke-RestMethod https://checkip.amazonaws.com).Trim()
```

![lab-015-scrn-07](images/lab-015-scrn-07.png)
_Gambar 7. CLI memakai user/lab015-user; upload dan ls berhasil; IP publik laptop 140.213.29.245._

### Step 4 — Membuat dan memasang bucket policy

Bucket → **Permissions** → **Bucket policy** → **Edit**, lalu tempel policy berikut (IP = IP publik laptop):

```json
{
  "Version": "2012-10-17",
  "Id": "Lab015Policy",
  "Statement": [
    {
      "Sid": "DenyJikaBukanDariIPLaptop",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": [
        "arn:aws:s3:::lab015-bram-43324002",
        "arn:aws:s3:::lab015-bram-43324002/*"
      ],
      "Condition": {
        "NotIpAddress": { "aws:SourceIp": "140.213.29.245/32" }
      }
    }
  ]
}
```

Policy ini tidak memberi izin apa pun. Izin tetap datang dari IAM (`AmazonS3FullAccess`); bucket policy hanya menjadi "pagar" yang menolak semua request dari luar IP tersebut, siapa pun pengirimnya.

![lab-015-scrn-08](images/lab-015-scrn-08.png)
_Gambar 8. Bucket policy tersimpan: Deny s3:* bila aws:SourceIp bukan 140.213.29.245/32._

## Pengujian & Validasi

### Uji 1 — Dari IP laptop (harus berhasil)

```powershell
aws s3 cp file2.txt s3://lab015-bram-43324002/ --profile lab015
aws s3 ls s3://lab015-bram-43324002/ --profile lab015
aws s3 cp s3://lab015-bram-43324002/file1.txt download1.txt --profile lab015
Get-Content download1.txt
```

![lab-015-scrn-09](images/lab-015-scrn-09.png)
_Gambar 9. Dengan policy aktif dan IP cocok: upload file2, ls 2 objek, download file1 berhasil._

### Uji 2 — IP di policy diganti (harus ditolak)

Panduan meminta mencoba dari IP lain. Cara paling mudah: IP di policy diganti ke `203.0.113.10/32` (rentang IP khusus dokumentasi, pasti bukan IP laptop), sehingga laptop sekarang dianggap "IP lain".

![lab-015-scrn-10](images/lab-015-scrn-10.png)
_Gambar 10. Setelah IP diganti, konsole pun ditolak: role AccountFullAccessRole terkena "explicit deny in a resource-based policy"; tombol Edit/Delete bucket policy nonaktif._

![lab-015-scrn-11](images/lab-015-scrn-11.png)
_Gambar 11. CLI ditolak: ListObjectsV2 AccessDenied (explicit deny) dan HeadObject 403 Forbidden, walau user punya AmazonS3FullAccess._

### Uji 3 — Membuka kembali bucket yang terkunci

Panduan memakai perintah `aws s3api delete-bucket-policy --bucket lab015-bucket` dengan **kredensial root**. Akun yang dipakai ternyata **project account** dari AWS *new experience* (login Google, project "Proof of Concept"): akun ini dimiliki AWS Builder ID, tidak punya login root, dan konsole berjalan sebagai role `AccountFullAccessRole`, yang ikut terblokir oleh `Principal: "*"`.

Penggantinya adalah fitur **IAM → Root access management → Privileged action: Delete S3 bucket policy**, yang menjalankan sesi istimewa setara root khusus untuk menghapus bucket policy yang salah konfigurasi. S3 URI harus ditulis lengkap `s3://lab015-bram-43324002` (tanpa `s3://` muncul error *S3 bucket URI is invalid*).

![lab-015-scrn-12](images/lab-015-scrn-12.png)
_Gambar 12. IAM Root access management: privileged action Delete S3 bucket policy untuk s3://lab015-bram-43324002._

![lab-015-scrn-13](images/lab-015-scrn-13.png)
_Gambar 13. Bucket policy on S3 bucket lab015-bram-43324002 deleted._

![lab-015-scrn-14](images/lab-015-scrn-14.png)
_Gambar 14. Akses pulih: ls menampilkan 2 objek, download file2 berhasil._

![lab-015-scrn-15](images/lab-015-scrn-15.png)
_Gambar 15. Tab Permissions: No policy to display; tombol Edit aktif kembali._

| Uji | Kondisi | Hasil | Arti |
| --- | --- | --- | --- |
| Sebelum policy | IAM Allow saja | ✅ upload + ls | Izin dari `AmazonS3FullAccess` |
| Policy, IP cocok | Deny tidak berlaku | ✅ upload, ls, download | Pagar IP lolos |
| Policy, IP diganti | Deny berlaku | ❌ AccessDenied / 403 (CLI dan konsole) | **Explicit Deny > Allow** |
| Policy dihapus via Root access management | tidak ada Deny | ✅ ls + download | Bucket terbuka kembali |

## Cleanup

| Urutan | Resource | Cara | Hasil |
| --- | --- | --- | --- |
| 1 | Bucket + 2 objek | `aws s3 rb s3://lab015-bram-43324002 --force --profile lab015` | `delete:` file1, file2, `remove_bucket` |
| 2 | Profil CLI `lab015` | hapus `~/.aws/credentials` dan `~/.aws/config` | `aws configure list-profiles` kosong |
| 3 | CSV access key + folder `lab015-kerja` | `Remove-Item` | `Test-Path` = False |
| 4 | Access key `lab015-user` | Deactivate → Delete | Access keys (0) |
| 5 | IAM user `lab015-user` | Delete (`confirm`) | IAM users kosong |
| 6 | Cek S3 | konsole S3 | Halaman awal S3 (tidak ada bucket) |

```text
PS> aws s3 rb s3://lab015-bram-43324002 --force --profile lab015
delete: s3://lab015-bram-43324002/file1.txt
delete: s3://lab015-bram-43324002/file2.txt
remove_bucket: lab015-bram-43324002
PS> Remove-Item "$HOME\.aws\credentials", "$HOME\.aws\config"
PS> aws configure list-profiles
PS>
```

![lab-015-scrn-16](images/lab-015-scrn-16.png)
_Gambar 16. Folder kerja lab015-kerja (berisi CSV access key) terhapus: Test-Path False._

![lab-015-scrn-17](images/lab-015-scrn-17.png)
_Gambar 17. Access key dinonaktifkan; terakhir dipakai untuk s3 di ap-southeast-2 (Access key ID disensor)._

![lab-015-scrn-18](images/lab-015-scrn-18.png)
_Gambar 18. Dialog hapus access key (Access key ID disensor)._

![lab-015-scrn-19](images/lab-015-scrn-19.png)
_Gambar 19. Access key deleted: Access keys (0)._

![lab-015-scrn-20](images/lab-015-scrn-20.png)
_Gambar 20. User lab015-user deleted; daftar IAM users kosong._

![lab-015-scrn-21](images/lab-015-scrn-21.png)
_Gambar 21. Konsole S3 menampilkan halaman awal karena tidak ada bucket tersisa._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| `Version` policy dari panduan `2026-03-18` | Bukan versi bahasa policy yang valid | Pakai `2012-10-17` |
| `Resource` panduan hanya ARN bucket | Operasi objek memakai ARN `bucket/*` | Tambahkan `arn:aws:s3:::lab015-bram-43324002/*` |
| Konsole ikut terkunci setelah IP diganti | Login konsole = role `AccountFullAccessRole`, termasuk dalam `Principal: "*"` | Gunakan IAM Root access management |
| Tidak ada kredensial root untuk `delete-bucket-policy` | Project account (AWS new experience) tidak punya login root | Privileged action **Delete S3 bucket policy** |
| *S3 bucket URI is invalid* | URI ditulis tanpa `s3://` | Tulis `s3://lab015-bram-43324002` |
| Folder kerja tidak bisa dihapus | Masih dibuka proses lain (Explorer/terminal) | Tutup prosesnya, hapus ulang |
| Kolom konfirmasi hapus access key tampak terisi | Itu hanya placeholder | Ketik Access key ID secara manual |

## Kesimpulan

Bucket policy adalah resource-based policy yang dievaluasi bersama identity-based policy. Walaupun `lab015-user` punya `AmazonS3FullAccess`, satu pernyataan **explicit Deny** dengan kondisi `NotIpAddress` cukup untuk menolak semua request dari luar IP yang diizinkan, termasuk dari konsole. Karena `Principal: "*"` juga mengenai identitas admin, policy seperti ini bisa mengunci bucket; pada project account, jalan keluarnya adalah privileged action **Delete S3 bucket policy** di IAM Root access management. Pelajaran praktisnya: uji policy Deny dengan hati-hati, pastikan IP publik stabil, dan selalu tahu cara membuka kunci sebelum memasang Deny untuk semua principal.
