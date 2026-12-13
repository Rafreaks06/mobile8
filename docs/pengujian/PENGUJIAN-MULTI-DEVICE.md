# Pengujian Notifikasi ke Beberapa Device

Dokumen ini mencatat pengujian pengiriman notifikasi FCM ke beberapa device
sekaligus. Pengujian memakai tiga emulator Android, tiga akun Firebase
berbeda, dan satu kali kirim dari backend ke tiga device terpilih.

Tanggal pengujian: **13 Desember 2026**

## Tujuan

1. Membuktikan satu akun backend bisa mengirim ke beberapa device sekaligus.
2. Membuktikan web admin / API bisa memilih device tanpa menempel token FCM
   di browser (token tetap di server).
3. Membuktikan notifikasi bergambar (image) tampil di ketiga emulator.
4. Memenuhi pengujian yang sebelumnya masih berstatus **Belum dites** pada
   README aplikasi dan backend.

## Prasyarat

- Backend `notification_api` berjalan dan database `campus_notification`
  sudah di-import dari `schema.sql`.
- File `notification_api/service-account.json` tersedia (tidak di-commit).
- Emulator memakai system image **Google APIs** (bukan AOSP), karena FCM
  membutuhkan Google Play Services.
- Aplikasi memakai `API_BASE_URL` default emulator:
  `http://10.0.2.2:5000/api`.

## Menyiapkan Emulator

```bash
export ANDROID_SDK_ROOT=$HOME/Android/Sdk

# Sekali saja
$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager \
  "emulator" "system-images;android-35;google_apis;x86_64"

for n in 1 2 3; do
  $ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager create avd \
    -n emu$n -k "system-images;android-35;google_apis;x86_64" -d pixel_6 --force
done

# Jalankan (emu1 memakai renderer software, emu2/emu3 memakai GPU host)
$ANDROID_SDK_ROOT/emulator/emulator -avd emu1 -no-snapshot -memory 1536 \
  -cores 2 -gpu swiftshader_indirect -no-audio &
$ANDROID_SDK_ROOT/emulator/emulator -avd emu2 -no-snapshot -memory 1536 \
  -cores 2 -gpu host -no-audio &
$ANDROID_SDK_ROOT/emulator/emulator -avd emu3 -no-snapshot -memory 1536 \
  -cores 2 -gpu host -no-audio &
```

Catatan dari pengujian:

- Tiga emulator boot **bersamaan** sempat membuat `QEMU2 main loop` hang pada
  satu emulator. Solusinya: satu emulator memakai `-gpu swiftshader_indirect`
  supaya tidak berebut iGPU.
- RAM 16 GB (2 GB dipakai iGPU) cukup untuk 3 emulator `-memory 1536`.
- Emulator kadang start dalam posisi landscape. Paksa portrait:

```bash
adb -s emulator-5556 shell settings put system accelerometer_rotation 0
adb -s emulator-5556 shell settings put system user_rotation 0
```

## Akun dan Data Mahasiswa

Tiga akun Firebase dibuat lewat Identity Toolkit (`accounts:signUp`), lalu
profilnya diisi lewat endpoint `PUT /api/me`:

| Emulator | Serial | Akun | Nama | NIM | Prodi | Angkatan | No. HP | device_id |
|---|---|---|---|---|---|---|---|---|
| emu1 | `emulator-5554` | tesemu1@gmail.com | Rizky Pratama | 1124160001 | Sistem Informasi | 2024 | 081234567801 | 7 |
| emu2 | `emulator-5556` | tesemu2@gmail.com | Dewi Lestari | 1124160002 | Teknik Informatika | 2024 | 081234567802 | 12 |
| emu3 | `emulator-5558` | tesemu3@gmail.com | Bagas Saputra | 1124160003 | Sistem Informasi | 2024 | 081234567803 | 14 |

Login di emulator dilakukan sekali per akun; token FCM didaftarkan otomatis
oleh aplikasi lewat `POST /api/me/devices` setelah login berhasil.

## Langkah Pengujian

1. Login di ketiga emulator dengan akun masing-masing.
2. Isi profil (NIM, prodi, angkatan, no HP) sehingga badge
   "Lengkapi profil Anda" hilang.
3. Kirim notifikasi bergambar lewat API:

```bash
curl -X POST http://127.0.0.1:5000/api/notifications \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $ADMIN_API_KEY" \
  -d '{
    "target_type": "devices",
    "device_ids": [7, 12, 14],
    "title": "Pengumuman Wisuda Periode II",
    "body": "Pendaftaran wisuda dibuka 15 Desember sampai 10 Januari 2027. Berkas diunggah lewat portal akademik, jangan menunggu hari terakhir.",
    "image": "https://images.pexels.com/photos/267885/pexels-photo-267885.jpeg?w=800&h=400&fit=crop"
  }'
```

4. Periksa respons backend, notification tray, kotak masuk, dan detail
   notifikasi pada ketiga emulator.

## Hasil

Respons backend:

```json
{
  "data": {
    "id": 6,
    "device_count": 3,
    "recipient_count": 3,
    "sent_count": 3,
    "failed_count": 0,
    "results": [
      { "device_id": 7,  "email": "tesemu1@gmail.com", "status": 200 },
      { "device_id": 12, "email": "tesemu2@gmail.com", "status": 200 },
      { "device_id": 14, "email": "tesemu3@gmail.com", "status": 200 }
    ]
  },
  "message": "Notifikasi disimpan & dikirim",
  "success": true
}
```

| No | Pengujian | Hasil yang diharapkan | Hasil aktual | Status |
|---|---|---|---|---|
| 1 | Login di 3 emulator | Dashboard tampil di ketiganya | Tampil, masing-masing akun berbeda | Lulus |
| 2 | Profil mahasiswa | NIM/prodi/angkatan/HP tersimpan | 1124160001–0003 tersimpan dan tampil di Dashboard | Lulus |
| 3 | Web Admin → Device | 3 device terdaftar | 3 device (id 7, 12, 14) | Lulus |
| 4 | Kirim tanpa memilih device | API menolak 422 | `device_ids` wajib, respons 422 | Lulus |
| 5 | Kirim ke 3 device | `sent_count` 3, `failed_count` 0 | 3 terkirim, 0 gagal | Lulus |
| 6 | Notifikasi foreground | Muncul bergambar di ketiganya | Muncul dengan gambar wisuda | Lulus |
| 7 | Notifikasi background | Muncul di notification tray | Muncul di ketiga tray | Lulus |
| 8 | Gambar notifikasi | Tampil tanpa teks polos | Tampil (BigPicture) di ketiga device | Lulus |
| 9 | Kotak Masuk | Notifikasi yang sama tampil | Tampil dengan thumbnail | Lulus |
| 10 | Detail notifikasi | Judul, isi, dan gambar tampil | Tampil lengkap | Lulus |
| 11 | Tap notifikasi saat terminated | Detail notifikasi terbuka | Detail terbuka | Lulus |

Catatan: pada percobaan pertama emu3 sempat tampil **tanpa gambar** karena
unduhan gambar gagal sesaat. Perbaikan di aplikasi: unduhan gambar dicoba
ulang sampai 3 kali (timeout 20 detik per percobaan) sebelum notifikasi
ditampilkan.

## Screenshot

| File | Isi |
|---|---|
| `gambar/01-dashboard-3-emulator.png` | Dashboard tiga akun: nama, NIM 1124160001–0003, prodi, dan gambar notifikasi terakhir |
| `gambar/02-notifikasi-bergambar-3-emulator.png` | Notification tray ketiga emulator dengan notifikasi bergambar |
| `gambar/03-inbox-3-emulator.png` | Kotak Masuk ketiga akun dengan thumbnail gambar |
| `gambar/04-detail-notifikasi.png` | Halaman detail: judul, isi, dan gambar notifikasi |

![Dashboard tiga emulator](gambar/01-dashboard-3-emulator.png)

![Notifikasi bergambar di tiga emulator](gambar/02-notifikasi-bergambar-3-emulator.png)

![Kotak masuk tiga emulator](gambar/03-inbox-3-emulator.png)

![Detail notifikasi](gambar/04-detail-notifikasi.png)

## Catatan Keamanan

- FCM token **tidak** ditampilkan di screenshot. Bagian
  "Info teknis: FCM Token" sengaja dipotong dari gambar.
- `X-API-Key` di contoh curl dibaca dari `.env`, tidak ditulis langsung.
- Jangan commit `.env`, `service-account.json`, API key, atau token asli.
