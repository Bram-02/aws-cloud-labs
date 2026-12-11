# Lab-013 — An S3 Bucket Accessed via AWS CLI

Tingkat kesulitan: 1 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Membuat bucket **Amazon S3** lalu mengaksesnya dari komputer klien (laptop Windows) menggunakan **AWS CLI**: menampilkan daftar bucket dan objek, meng-upload, dan men-download file.

## Diagram Arsitektur

![lab-013-arch-01](images/lab-013-arch-01.png)
_Sumber diagram: panduan lab dosen (AWS-Labs_PDS-2026)._

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| Amazon S3 | Layanan penyimpanan objek; diakses lewat API, bukan sistem file biasa | bucket `lab013-bram-43324002` |
| Bucket | Wadah objek; namanya unik di seluruh dunia (*global namespace*) | Sydney, Block Public Access aktif |
| Object & key | File beserta metadata; "folder" hanyalah awalan (*prefix*) pada key | `file1.txt`, `folder1/file3.txt` |
| AWS CLI v2 | Program baris perintah untuk memanggil API AWS | `aws s3 ls / cp / rb` |
| Named profile | Kumpulan kredensial + region di `~/.aws/credentials` dan `~/.aws/config` | profile `lab013` |
| IAM access key | Kredensial programatik milik IAM user | milik `lab013-user` |

## Langkah-langkah

### Step 1 — Membuat bucket S3

Nama `lab013-bucket` di panduan kemungkinan sudah dipakai akun lain, karena nama bucket unik secara global. Karena itu dipakai `lab013-bram-43324002`. Opsi lain dibiarkan default: ACLs disabled, Block all public access, versioning off, enkripsi SSE-S3.

![lab-013-scrn-01](images/lab-013-scrn-01.png)
_Gambar 1. Create bucket: region Sydney, General purpose, nama lab013-bram-43324002, ACLs disabled._

![lab-013-scrn-02](images/lab-013-scrn-02.png)
_Gambar 2. Block all public access aktif, versioning disable._

![lab-013-scrn-03](images/lab-013-scrn-03.png)
_Gambar 3. Enkripsi default SSE-S3, storage class Standard._

![lab-013-scrn-04](images/lab-013-scrn-04.png)
_Gambar 4. Bucket lab013-bram-43324002 berhasil dibuat (Objects 0)._

### Step 2 — Instalasi AWS CLI v2

```powershell
msiexec.exe /i https://awscli.amazonaws.com/AWSCLIV2.msi
aws --version
```

![lab-013-scrn-05](images/lab-013-scrn-05.png)
_Gambar 5. Installer AWS CLI v2 untuk Windows._

![lab-013-scrn-06](images/lab-013-scrn-06.png)
_Gambar 6. aws --version: aws-cli/2.43.7._

### Step 3 — IAM user dan access key

Login konsole memakai role `AccountFullAccessRole` (project account AWS, masuk lewat Google) yang berakses penuh, jadi access key **tidak** dibuat untuk identitas itu. Sebagai gantinya dibuat IAM user **`lab013-user`** tanpa akses console, dengan policy `AmazonS3FullAccess`, lalu access key dengan use case *Command Line Interface*.

![lab-013-scrn-07](images/lab-013-scrn-07.png)
_Gambar 7. IAM user lab013-user (policy AmazonS3FullAccess) dibuat._

![lab-013-scrn-08](images/lab-013-scrn-08.png)
_Gambar 8. Access key untuk CLI; secret tidak ditampilkan (Access key ID disensor)._

### Step 4 — Konfigurasi AWS CLI

Dipakai *named profile* `lab013` supaya terpisah dari kredensial lain dan mudah dihapus. Secret key diketik tanpa di-screenshot; verifikasi memakai `configure list` yang menyamarkan key.

```powershell
aws configure --profile lab013      # access key, secret, ap-southeast-2, json
aws configure list --profile lab013
$env:AWS_PROFILE = "lab013"
aws sts get-caller-identity
```

AWS CLI versi baru juga menawarkan konfigurasi *AWS skills / MCP server* untuk agen AI. Opsi itu tidak dipilih karena tidak dibutuhkan lab ini dan agar agen AI tidak mendapat akses ke akun AWS.

![lab-013-scrn-09](images/lab-013-scrn-09.png)
_Gambar 9. Profile lab013 tersamar dan sts get-caller-identity = user/lab013-user._

## Pengujian & Validasi

```powershell
mkdir lab-013; cd lab-013
"Halo dari Bram - file 1" | Out-File file1.txt -Encoding utf8
"Halo dari Bram - file 2" | Out-File file2.txt -Encoding utf8
"NIM 43324002"            | Out-File file3.txt -Encoding utf8
aws s3 ls
aws s3 ls s3://lab013-bram-43324002
aws s3 cp file1.txt s3://lab013-bram-43324002
aws s3 cp file2.txt s3://lab013-bram-43324002
aws s3 cp file3.txt s3://lab013-bram-43324002/folder1/
aws s3 ls s3://lab013-bram-43324002 --recursive
aws s3 cp s3://lab013-bram-43324002/file1.txt file1-copied-back.txt
type file1-copied-back.txt
```

![lab-013-scrn-10](images/lab-013-scrn-10.png)
_Gambar 10. Membuat folder lab-013 dan tiga file; aws s3 ls menampilkan bucket, isi bucket masih kosong._

![lab-013-scrn-11](images/lab-013-scrn-11.png)
_Gambar 11. Upload file1, file2, dan folder1/file3 dengan aws s3 cp; ls --recursive menampilkan 3 objek._

![lab-013-scrn-12](images/lab-013-scrn-12.png)
_Gambar 12. Download file1 menjadi file1-copied-back.txt; isinya sama dengan file asli._

![lab-013-scrn-13](images/lab-013-scrn-13.png)
_Gambar 13. Console S3 menampilkan Objects (3) hasil upload dari CLI._

| Uji | Hasil | Arti |
| --- | --- | --- |
| `aws sts get-caller-identity` | ✅ `user/lab013-user` | CLI memakai IAM user khusus, bukan identitas konsole berakses penuh |
| `aws s3 ls` | ✅ bucket terlihat | Kredensial dan region benar |
| `aws s3 cp` (upload) | ✅ 3 objek, termasuk `folder1/file3.txt` | Upload dari laptop berhasil; "folder" = prefix key |
| `aws s3 cp` (download) | ✅ isi `file1-copied-back.txt` = file asli | Download dari S3 berhasil |
| Console S3 | ✅ Objects (3) | Objek dari CLI benar-benar tersimpan di S3 |

## Cleanup

| Urutan | Resource | Cara | Hasil |
| --- | --- | --- | --- |
| 1 | Bucket + 3 objek | `aws s3 rb s3://lab013-bram-43324002 --force` | Dihapus; `aws s3 ls` kosong |
| 2 | Profile `lab013` | hapus `$env:AWS_PROFILE`, `~/.aws/credentials`, `~/.aws/config` | `list-profiles` kosong |
| 3 | File CSV + folder lokal `lab-013` | `Remove-Item` | Dihapus |
| 4 | Access key `lab013-user` | Deactivate → Delete | Access keys (0) |
| 5 | IAM user `lab013-user` | Delete | IAM users (0) |

![lab-013-scrn-14](images/lab-013-scrn-14.png)
_Gambar 14. Cleanup: aws s3 rb --force menghapus 3 objek dan bucket; aws s3 ls kosong._

![lab-013-scrn-15](images/lab-013-scrn-15.png)
_Gambar 15. Cleanup: profile lab013 dan file ~/.aws/credentials + config dihapus._

![lab-013-scrn-16](images/lab-013-scrn-16.png)
_Gambar 16. Cleanup: file CSV access key dan folder lokal lab-013 dihapus._

![lab-013-scrn-17](images/lab-013-scrn-17.png)
_Gambar 17. Console S3 tidak memiliki bucket lagi._

![lab-013-scrn-18](images/lab-013-scrn-18.png)
_Gambar 18. Access key dinonaktifkan; terakhir dipakai untuk s3 di ap-southeast-2 (Access key ID disensor)._

![lab-013-scrn-19](images/lab-013-scrn-19.png)
_Gambar 19. Access key dihapus: Access keys (0)._

![lab-013-scrn-20](images/lab-013-scrn-20.png)
_Gambar 20. IAM user lab013-user dihapus: IAM users (0)._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Nama `lab013-bucket` dari panduan | Nama bucket unik global, kemungkinan sudah dipakai | Pakai `lab013-bram-43324002` |
| Access key untuk "user sendiri" | Identitas konsole berakses penuh (`AccountFullAccessRole`) | IAM user khusus `lab013-user` |
| `aws configure` menampilkan secret key saat diketik | Input CLI tidak disamarkan | Tidak di-screenshot; verifikasi dengan `aws configure list` |
| Muncul tawaran konfigurasi AWS MCP untuk agen AI | Fitur baru AWS CLI | Tidak dipilih (hapus centang Gemini CLI) |
| Pencarian "console S3" membuka S3 Glacier | Kata kunci pencarian kurang tepat | Cari "S3" saja |

## Kesimpulan

AWS CLI memungkinkan pengelolaan S3 langsung dari terminal: daftar bucket, upload, dan download dilakukan dengan perintah singkat yang memanggil API S3 memakai access key IAM. Folder di S3 hanyalah awalan nama objek. Dengan named profile, IAM user khusus, serta penghapusan bucket, kredensial, profile, dan user setelah lab, akses programatik tetap terkendali dan tidak meninggalkan biaya maupun kredensial yang terlupa.
