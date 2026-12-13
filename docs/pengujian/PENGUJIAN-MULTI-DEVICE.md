# Pengujian Notifikasi ke Beberapa Device

Dokumen ini mencatat pengujian pengiriman notifikasi FCM ke beberapa
device sekaligus. Pengujian memakai beberapa emulator Android dengan satu
akun Firebase yang sama, sehingga satu user memiliki beberapa FCM token
di backend.

Tanggal pengujian: **13 Desember 2026**

## Tujuan

1. Membuktikan satu user bisa mendaftarkan lebih dari satu device.
2. Membuktikan web admin bisa mengirim notifikasi ke beberapa device
   terpilih tanpa menempel token FCM di browser.
3. Memenuhi pengujian yang sebelumnya masih berstatus **Belum dites** pada
   README aplikasi dan backend.

## Prasyarat

- Backend `notification_api` berjalan dan database `campus_notification`
  sudah di-import dari `schema.sql`.
- File `notification_api/service-account.json` tersedia (tidak di-commit).
- Emulator Android memakai system image **Google APIs** (bukan AOSP),
  karena FCM membutuhkan Google Play Services.
- Aplikasi dijalankan dengan `API_BASE_URL` default emulator:
  `http://10.0.2.2:5000/api`.

## Menyiapkan Emulator

```bash
export ANDROID_SDK_ROOT=$HOME/Android/Sdk

# Sekali saja
$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager \
  "emulator" "system-images;android-35;google_apis;x86_64"

$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager create avd \
  -n emu1 -k "system-images;android-35;google_apis;x86_64" -d pixel_6
$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager create avd \
  -n emu2 -k "system-images;android-35;google_apis;x86_64" -d pixel_6
$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager create avd \
  -n emu3 -k "system-images;android-35;google_apis;x86_64" -d pixel_6

# Jalankan (terminal terpisah atau tambahkan &)
$ANDROID_SDK_ROOT/emulator/emulator -avd emu1 -no-snapshot -memory 2048 -cores 2 &
$ANDROID_SDK_ROOT/emulator/emulator -avd emu2 -no-snapshot -memory 2048 -cores 2 &
$ANDROID_SDK_ROOT/emulator/emulator -avd emu3 -no-snapshot -memory 2048 -cores 2 &
```

Cek device yang aktif:

```bash
adb devices
flutter devices
```

Jalankan aplikasi di setiap emulator (satu terminal per emulator):

```bash
flutter run -d emulator-5554
flutter run -d emulator-5556
flutter run -d emulator-5558
```

## Langkah Pengujian

1. Login dengan akun Firebase yang sama di ketiga emulator.
2. Buka Dashboard, pastikan tidak ada error koneksi ke backend.
3. Buka web admin `http://localhost:5000`, isi API key.
4. Buka halaman **Device**. Pastikan ada tiga baris device dengan pemilik
   yang sama (satu user, tiga token).
5. Buka halaman **Kirim Notifikasi**.
6. Pilih tujuan **Beberapa device (pilih)**, lalu centang ketiga device.
7. Isi judul dan isi pesan, lalu klik **Kirim Notifikasi**.
8. Pastikan hasil menunjukkan:
   - `device_count: 3`
   - `sent_count: 3`
   - `failed_count: 0`
9. Cek notifikasi di ketiga emulator:
   - aplikasi dibuka (foreground),
   - aplikasi di background,
   - aplikasi ditutup/terminated lalu notifikasi di-tap.
10. Buka **Kotak Masuk** di ketiga emulator. Notifikasi yang sama harus
    muncul, dan badge berkurang setelah dibaca.
11. Buka halaman **Riwayat** di web admin. Target harus tampil sebagai
    `📱 3 device`, dengan jumlah terbaca yang bertambah.

## Skenario dan Hasil

| No | Pengujian | Hasil yang diharapkan | Hasil aktual | Status |
|---|---|---|---|---|
| 1 | Login di 3 emulator | Dashboard tampil di ketiganya | | Belum dijalankan |
| 2 | Web Admin → Device | 3 device di bawah 1 user | | Belum dijalankan |
| 3 | Kirim tanpa memilih device | Web admin menolak, API 422 | | Belum dijalankan |
| 4 | Kirim ke 3 device terpilih | `device_count` 3, `sent_count` 3, `failed_count` 0 | | Belum dijalankan |
| 5 | Notifikasi foreground | Muncul di ketiga emulator | | Belum dijalankan |
| 6 | Notifikasi background | Muncul di notification tray ketiga emulator | | Belum dijalankan |
| 7 | Tap notifikasi saat terminated | Detail notifikasi terbuka | | Belum dijalankan |
| 8 | Kotak Masuk di 3 emulator | Notifikasi yang sama tampil | | Belum dijalankan |
| 9 | Tandai dibaca | Badge dan status baca berkurang | | Belum dijalankan |
| 10 | Riwayat web admin | Target `📱 3 device` dan jumlah terbaca benar | | Belum dijalankan |

## Daftar Screenshot

Simpan gambar di folder [`gambar/`](gambar/) dengan nama berikut:

| File | Isi yang diambil |
|---|---|
| `01-web-admin-3-device.png` | Halaman Device: tiga emulator terdaftar di bawah satu user |
| `02-form-pilih-3-device.png` | Form Kirim Notifikasi dengan tiga device dicentang |
| `03-hasil-3-berhasil.png` | Hasil kirim: device 3, berhasil 3, gagal 0 |
| `04-foreground-3-emulator.png` | Notifikasi foreground di tiga emulator |
| `05-background-3-emulator.png` | Notification tray di tiga emulator |
| `06-inbox-3-emulator.png` | Kotak Masuk di tiga emulator |
| `07-riwayat-pengiriman.png` | Riwayat web admin dengan target `📱 3 device` |

Mengambil screenshot per emulator:

```bash
adb -s emulator-5554 exec-out screencap -p > docs/pengujian/gambar/04-emu1.png
adb -s emulator-5556 exec-out screencap -p > docs/pengujian/gambar/04-emu2.png
adb -s emulator-5558 exec-out screencap -p > docs/pengujian/gambar/04-emu3.png
```

Membuka notification tray sebelum screenshot:

```bash
adb -s emulator-5554 shell cmd statusbar expand-notifications
```

Menggabungkan tiga screenshot menjadi satu gambar (opsional, butuh
ImageMagick):

```bash
magick montage 04-emu1.png 04-emu2.png 04-emu3.png -tile 3x1 -geometry +8+8 04-foreground-3-emulator.png
```

## Catatan Keamanan

- **Sensor/blur FCM token** di screenshot. Token yang terlihat bisa dipakai
  orang lain untuk mengirim notifikasi ke device tersebut.
- Jangan commit `.env`, `service-account.json`, API key, atau token asli.
- File `service-account.json` dan `.env` sudah ada di `.gitignore` backend.
