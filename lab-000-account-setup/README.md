# Lab-000 — Pembuatan & Pengamanan Akun AWS

Tingkat kesulitan: 1 · Tanggal: 26 November 2026 · Status: ✅ selesai

## Tujuan

Menyiapkan akun AWS pribadi yang aman dan tidak menimbulkan tagihan, sebelum mengerjakan Lab-001 sampai Lab-018.

## Hasil

| Keterangan | Nilai |
| --- | --- |
| Account ID | 9514-7542-4718 |
| Plan | **Free** — kredit $100, berlaku sampai 26 Mei 2027 (182 hari) |
| Region kerja | Asia Pacific (Sydney) `ap-southeast-2` |
| Login | AWS Builder ID via Google (email khusus AWS) |
| Keamanan | Recovery email + MFA (authenticator app) |

## Dasar Teori Singkat

- **Free plan**: akun baru mendapat kredit $100 (bisa sampai $200 lewat aktivitas onboarding). Kartu **tidak ditagih**; akun ditutup setelah 6 bulan atau saat kredit habis, kecuali di-upgrade ke Paid plan.
- **Project**: pendaftaran AWS versi baru mengelompokkan resource per project (di sini *Proof of Concept*) dan mengatur izin aksesnya otomatis.
- **MFA**: verifikasi kedua saat login berupa kode 6 digit dari aplikasi di HP.
- **Region**: lokasi pusat data AWS. Resource di satu region tidak terlihat di region lain.

## Langkah-langkah

### 1. Email khusus AWS
Email baru disiapkan khusus untuk akun AWS, supaya notifikasi tagihan dan keamanan terpisah dari email pribadi.

### 2. Mendaftar akun AWS
1. Buka `https://aws.amazon.com` → **Create an AWS Account**, masuk dengan email khusus tadi.
2. Pilih **Free plan**.
3. Isi data kontak. Alamat Indonesia tidak ditemukan pencarian otomatis → klik **Enter address manually**. Nomor HP ditulis tanpa angka 0 di depan (kode +62).
4. Isi kartu debit/kredit untuk verifikasi identitas, lalu verifikasi nomor HP.

![lab-000-scrn-01](images/lab-000-scrn-01.png)
_Gambar 1. Halaman Enter your contact details._

![lab-000-scrn-02](images/lab-000-scrn-02.png)
_Gambar 2. Login pertama ke AWS Console (Account ID 9514-7542-4718, region Sydney, project Proof of Concept)._

### 3. Memastikan Free plan
Buka **Manage billing**. Pastikan *Current plan* = **Free** dan *Amount due* = $0.00. Tombol **Upgrade** tidak diklik.

![lab-000-scrn-03](images/lab-000-scrn-03.png)
_Gambar 3. Billing: Free plan, kredit $100, sisa 182 hari._

> Selama di Free plan, AWS mengirim email saat kredit tersisa 50%, 25%, dan 10%, jadi budget alert terpisah tidak diperlukan.

### 4. Recovery email
Settings → klik **⋮** di samping nama akun → **Manage security and sign-in** → **Add recovery email** → isi email pribadi → masukkan kode OTP.

![lab-000-scrn-04](images/lab-000-scrn-04.png)
_Gambar 4. Menu akun: Manage security and sign-in._

![lab-000-scrn-05](images/lab-000-scrn-05.png)
_Gambar 5. Halaman Security sebelum diamankan (belum ada MFA)._

![lab-000-scrn-06](images/lab-000-scrn-06.png)
_Gambar 6. Form Add recovery email._

### 5. MFA (Authenticator app)
**Register device** → pilih **Authenticator app** → scan QR code dengan Google Authenticator di HP → masukkan kode 6 digit.

| Pilihan | Alasan |
| --- | --- |
| Built-in authenticator | ❌ hanya bisa dipakai di laptop ini |
| Security key | ❌ butuh alat fisik (YubiKey) |
| **Authenticator app** | ✅ bisa dipakai dari komputer mana pun |

![lab-000-scrn-07](images/lab-000-scrn-07.png)
_Gambar 7. Pilihan jenis MFA._

![lab-000-scrn-08](images/lab-000-scrn-08.png)
_Gambar 8. Authenticator app berhasil didaftarkan._

> QR code sengaja tidak di-screenshot: siapa pun yang memilikinya bisa membuat kode MFA untuk akun ini.

## Pengujian

| Yang dicek | Hasil |
| --- | --- |
| Billing → Current plan | Free, $0.00 |
| Security → Recovery email | Terisi |
| Security → MFA devices | 1 perangkat terdaftar |

## Catatan untuk Lab Berikutnya

- Akun pribadi **tidak dibersihkan otomatis** seperti AWS Academy. Setiap lab wajib diakhiri dengan **cleanup**.
- Layanan yang paling cepat menghabiskan kredit: **NAT Gateway** (Lab 003, 008), **Load Balancer** (Lab 005, 007, 008), **RDS** (Lab 009–011), **EFS** (Lab 018).
- File `.pem` dan access key **tidak pernah** di-commit ke GitHub.

## Kesimpulan

Akun siap dipakai: Free plan menjamin kartu tidak ditagih, dan recovery email + MFA melindungi akun dari akses yang tidak sah.
