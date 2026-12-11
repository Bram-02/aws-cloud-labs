# Lab-012 — A Simple DynamoDB Service

Tingkat kesulitan: 1 · Tanggal: 11 Desember 2026 · Status: ✅ selesai
Region: Asia Pacific (Sydney) `ap-southeast-2`

## Tujuan

Membuat tabel **Amazon DynamoDB** (database NoSQL terkelola), mengisinya dengan beberapa item, lalu mengakses dan mengubah isinya **dari luar AWS** menggunakan aplikasi desktop **NoSQL Workbench** dengan access key IAM.

## Alur

```
Laptop (NoSQL Workbench)
   │  access key IAM user "lab012-user" (policy AmazonDynamoDBFullAccess)
   ▼
DynamoDB API (ap-southeast-2)  ──►  tabel lab012  (partition key: id / Number)
   ▲
Console AWS (AccountFullAccessRole)  ── create table, create item, verifikasi
```

## Dasar Teori Singkat

| Istilah | Arti | Di lab ini |
| --- | --- | --- |
| DynamoDB | Database NoSQL *key-value / document* terkelola, tanpa server yang perlu diurus | tabel `lab012` |
| Partition key | Kunci utama item; menentukan partisi tempat data disimpan | `id` (Number) |
| Item & attribute | Satu baris data; atribut lain bebas (*schemaless*) | `name`, `role` (String) |
| On-demand capacity | Bayar per request, tanpa mengatur kapasitas | default table settings |
| RCU / WCU | Unit kapasitas baca / tulis yang terpakai per operasi | Scan 2 RCU, UpdateItem 1 WCU |
| IAM access key | Kredensial jangka panjang untuk akses programatik (CLI/SDK/aplikasi) | milik `lab012-user` |

## Langkah-langkah

### Step 1 — Membuat tabel dan item

Tabel `lab012` dibuat dengan partition key `id` (Number) dan *Default settings* (On-demand). Dua item ditambahkan lewat **Explore items → Create item**: (1, Bram, Student) dan (2, Anna, Manager).

![lab-012-scrn-01](images/lab-012-scrn-01.png)
_Gambar 1. Halaman unduhan NoSQL Workbench (versi Windows)._

![lab-012-scrn-02](images/lab-012-scrn-02.png)
_Gambar 2. Tabel lab012 sedang dibuat: partition key id (Number), mode On-demand._

![lab-012-scrn-03](images/lab-012-scrn-03.png)
_Gambar 3. Tabel lab012 berstatus Active._

![lab-012-scrn-04](images/lab-012-scrn-04.png)
_Gambar 4. Explore items lab012: masih kosong (0 item)._

![lab-012-scrn-05](images/lab-012-scrn-05.png)
_Gambar 5. Create item: id 1, name Bram, role Student._

![lab-012-scrn-06](images/lab-012-scrn-06.png)
_Gambar 6. Create item: id 2, name Anna, role Manager._

![lab-012-scrn-07](images/lab-012-scrn-07.png)
_Gambar 7. Scan lab012 di console: 2 item._

### Step 2 — IAM user khusus dan access key

Panduan dosen meminta access key untuk user sendiri. Login konsole akun ini (project account AWS, masuk lewat Google) memakai role **`AccountFullAccessRole`** yang punya akses penuh ke seluruh akun, dan role tidak bisa punya access key permanen. Selain itu, memberi access key jangka panjang dengan akses penuh sangat berisiko. Sebagai gantinya dibuat IAM user **`lab012-user`** tanpa akses console, hanya dengan policy **AmazonDynamoDBFullAccess** (*least privilege*), lalu access key dibuat untuk user itu. File CSV disimpan di luar folder repo dan pola `*accessKeys*.csv` sudah ada di `.gitignore`.

![lab-012-scrn-08](images/lab-012-scrn-08.png)
_Gambar 8. IAM: membuat user lab012-user (tanpa akses console)._

![lab-012-scrn-09](images/lab-012-scrn-09.png)
_Gambar 9. Policy AmazonDynamoDBFullAccess dipasang langsung ke user._

![lab-012-scrn-10](images/lab-012-scrn-10.png)
_Gambar 10. Review: console password None, policy AmazonDynamoDBFullAccess._

![lab-012-scrn-11](images/lab-012-scrn-11.png)
_Gambar 11. User lab012-user berhasil dibuat._

![lab-012-scrn-12](images/lab-012-scrn-12.png)
_Gambar 12. Access key dibuat; secret key tidak ditampilkan (Access key ID disensor)._

![lab-012-scrn-13](images/lab-012-scrn-13.png)
_Gambar 13. Access key aktif dengan deskripsi nosql-workbench (Access key ID disensor)._

![lab-012-scrn-14](images/lab-012-scrn-14.png)
_Gambar 14. File CSV access key dipindah ke folder kerja (di luar repo Git)._

### Step 3 — Koneksi NoSQL Workbench

NoSQL Workbench (Windows) → **Amazon DynamoDB → Launch → Add connection → Remote**: region `ap-southeast-2`, access key `lab012-user`, *Persist connection* **tidak** dicentang sehingga kredensial tidak tersimpan di laptop.

![lab-012-scrn-15](images/lab-012-scrn-15.png)
_Gambar 15. Halaman awal NoSQL Workbench._

![lab-012-scrn-16](images/lab-012-scrn-16.png)
_Gambar 16. Koneksi remote lab012 (ap-southeast-2) berhasil dibuat._

![lab-012-scrn-17](images/lab-012-scrn-17.png)
_Gambar 17. Operation builder terhubung; tabel lab012 terbaca dari laptop._

![lab-012-scrn-18](images/lab-012-scrn-18.png)
_Gambar 18. Scan dari NoSQL Workbench: 2 item._

## Pengujian & Validasi

Item `id` = 1 diubah dari Workbench dengan **Update item** (`SET role = "Cloud Engineer"`), lalu diverifikasi di console AWS.

![lab-012-scrn-19](images/lab-012-scrn-19.png)
_Gambar 19. Update item id 1: SET role = "Cloud Engineer" (String)._

![lab-012-scrn-20](images/lab-012-scrn-20.png)
_Gambar 20. UpdateItem berhasil; role Bram menjadi Cloud Engineer (1 WCU)._

![lab-012-scrn-21](images/lab-012-scrn-21.png)
_Gambar 21. Console AWS juga menampilkan role Bram = Cloud Engineer._

| Uji | Hasil | Arti |
| --- | --- | --- |
| Koneksi Workbench | ✅ tabel `lab012` terbaca | Access key + policy DynamoDB bekerja dari luar AWS |
| Scan dari Workbench | ✅ 2 item, 2 RCU | Data yang dibuat di console bisa dibaca dari laptop |
| UpdateItem dari Workbench | ✅ sukses, 1 WCU | Data bisa diubah dari laptop |
| Verifikasi di console | ✅ role Bram = Cloud Engineer | Perubahan benar-benar tersimpan di DynamoDB (cloud) |
| Last used access key | ✅ dynamodb, ap-southeast-2 | Key hanya dipakai untuk DynamoDB |

## Cleanup

| Urutan | Resource | Hasil |
| --- | --- | --- |
| 1 | Tabel DynamoDB `lab012` | Deleted → Tables (0) |
| 2 | Koneksi NoSQL Workbench | Tidak tersimpan (tidak di-*persist*) |
| 3 | Access key `lab012-user` | Deactivated → Deleted |
| 4 | IAM user `lab012-user` | Deleted → IAM users (0) |
| 5 | File `lab012-user_accessKeys.csv` di laptop | Dihapus |

![lab-012-scrn-22](images/lab-012-scrn-22.png)
_Gambar 22. Percobaan delete table dari Workbench (dibatalkan)._

![lab-012-scrn-23](images/lab-012-scrn-23.png)
_Gambar 23. Tabel lab012 dihapus dari console (Deleting)._

![lab-012-scrn-24](images/lab-012-scrn-24.png)
_Gambar 24. DynamoDB Tables (0)._

![lab-012-scrn-25](images/lab-012-scrn-25.png)
_Gambar 25. Koneksi Workbench tidak tersimpan (No active connections)._

![lab-012-scrn-26](images/lab-012-scrn-26.png)
_Gambar 26. Access key dinonaktifkan; terakhir dipakai untuk dynamodb di ap-southeast-2 (Access key ID disensor)._

![lab-012-scrn-27](images/lab-012-scrn-27.png)
_Gambar 27. Access key dihapus: Access keys (0)._

![lab-012-scrn-28](images/lab-012-scrn-28.png)
_Gambar 28. Dialog hapus user lab012-user._

![lab-012-scrn-29](images/lab-012-scrn-29.png)
_Gambar 29. User lab012-user dihapus: IAM users (0)._

![lab-012-scrn-30](images/lab-012-scrn-30.png)
_Gambar 30. File CSV access key dihapus dari laptop._

## Kendala & Solusi

| Kendala | Penyebab | Solusi |
| --- | --- | --- |
| Panduan meminta access key untuk "user sendiri" | Identitas konsole adalah role berakses penuh (`AccountFullAccessRole`); access key berakses penuh berbahaya | Buat IAM user khusus `lab012-user` dengan policy DynamoDB saja |
| Menu *Operation builder* di halaman awal tidak bisa diklik | Halaman awal hanya penjelasan | Klik **Launch** pada Amazon DynamoDB, lalu *Add connection* |
| Form Update item tidak menampilkan kolom isian | Perlu menambah baris ekspresi | Pilih **Set**, klik ⊕, isi attribute, operator `=`, type String, value |
| Delete table dari Workbench dibatalkan | Dialog konfirmasi tertutup / nama tidak cocok | Hapus tabel dari console AWS |
| Panduan menyebut Java (JRE) 17 | Hanya untuk DynamoDB local | Tidak diperlukan untuk koneksi Remote |

## Kesimpulan

DynamoDB memungkinkan pembuatan database NoSQL dalam hitungan detik tanpa mengelola server maupun kapasitas (mode on-demand). Data dapat diakses dari luar AWS melalui API menggunakan access key IAM, seperti yang dibuktikan NoSQL Workbench saat membaca dan mengubah item. Pemakaian IAM user khusus dengan izin terbatas, koneksi yang tidak menyimpan kredensial, serta penghapusan access key dan user setelah lab menunjukkan praktik keamanan kredensial yang baik.
