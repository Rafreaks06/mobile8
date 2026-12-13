# mobile8 — Flutter + Firebase + REST API

Aplikasi Flutter Materi 9 yang terhubung ke backend
`notification_api` (Flask + MySQL + Web Admin).

- Repo aplikasi (branch `Tugas`):
  https://github.com/Rafreaks06/mobile8/tree/Tugas
- Repo backend:
  https://github.com/Rafreaks06/notification_api

## Fitur

- Login email/password dengan Firebase Authentication
- Dashboard terhubung ke backend memakai Firebase ID Token
- Profil user tersimpan di MySQL dan bisa diubah dari aplikasi
- Program studi dipilih dari dropdown `GET /api/prodi-list`
- FCM token HP didaftarkan otomatis sebagai device backend
- Token FCM baru hasil refresh langsung disinkronkan ke backend
- Kotak Masuk notifikasi dengan filter belum dibaca
- Notifikasi ditandai dibaca saat Detail dibuka
- Notifikasi bisa dihapus dari Kotak Masuk dengan geser ke kiri
- Gambar notifikasi tampil di Kotak Masuk, Detail, dan Dashboard
- Notifikasi bergambar juga tampil di notification tray (`BigPictureStyle`)
  dengan unduhan gambar yang dicoba ulang sampai 3 kali
- Subscribe/unsubscribe topic `kelas`
- Logout menghapus device dari backend sebelum sign out
- Web admin bisa mengirim ke beberapa device sekaligus lewat pilihan
  **Beberapa device** (token FCM diambil dari database)

## Struktur Materi 9

```text
lib/
  api/
    api_config.dart              # base URL dan timeout
    api_service.dart             # semua pemanggilan REST API
  models/
    user_profile.dart            # model profil + fromJson
    app_notification.dart        # model notifikasi + fromJson
  screens/
    login_screen.dart            # form login Firebase
    dashboard_screen.dart        # sinkron login/device, badge, logout
    profile_screen.dart          # ubah profil + dropdown prodi
    inbox_screen.dart            # kotak masuk + hapus notifikasi
  notification_service.dart      # FCM foreground/background/token refresh
  notification_detail_screen.dart
  fcm_token_card.dart
  widgets/
    auth_wrapper.dart            # memilih Login atau Dashboard
test/
  widget_test.dart               # unit test model
```

## Menjalankan Backend

Backend berada di repo terpisah `notification_api`.

```bash
cd notification_api
python app.py
```

Pastikan MySQL berjalan dan database `campus_notification` sudah dibuat
dari `schema.sql`.

## Menjalankan Aplikasi

Emulator Android:

```bash
flutter pub get
flutter run
```

Default base URL emulator adalah `http://10.0.2.2:5000/api`.

HP fisik satu jaringan dengan laptop:

```bash
flutter run --dart-define=API_BASE_URL=http://IP-LAPTOP:5000/api
```

Lewat ngrok:

```bash
flutter run --dart-define=API_BASE_URL=https://ALAMAT-NGROK/api
```

Jangan commit alamat ngrok pribadi, API key, token, atau
`service-account.json`.

## Endpoint yang Dipakai Aplikasi

| Method | Endpoint | Fungsi |
|---|---|---|
| POST | `/api/me/login` | daftar/update user saat login |
| GET | `/api/me` | lihat profil sendiri |
| PUT | `/api/me` | ubah profil sendiri |
| POST | `/api/me/devices` | daftarkan FCM token |
| DELETE | `/api/me/devices/<fcm_token>` | hapus device saat logout |
| GET | `/api/me/notifications` | kotak masuk |
| PATCH | `/api/me/notifications/<id>/read` | tandai satu dibaca |
| PATCH | `/api/me/notifications/read-all` | tandai semua dibaca |
| DELETE | `/api/me/notifications/<id>` | hapus dari kotak masuk |
| GET | `/api/prodi-list` | daftar program studi |

Endpoint `/api/me/...` memakai header
`Authorization: Bearer <Firebase ID Token>`.

## Hasil Pengujian

Status diisi setelah pengujian end-to-end benar-benar dilakukan.

| No | Pengujian | Hasil yang diharapkan | Status |
|---|---|---|---|
| 1 | Login di aplikasi | Dashboard tampil | Lulus (13 Des 2026) |
| 2 | Web Admin -> Data User | User muncul dengan device terdaftar | Lulus (3 device, 3 akun uji) |
| 3 | Web Admin -> Device | Device Android muncul | Lulus (device id 7, 12, 14) |
| 4 | Ubah NIM, prodi, angkatan lalu simpan | Dashboard dan Web Admin berubah | Lulus (NIM 1124160001–0003) |
| 5 | Kirim notifikasi dari Web Admin | Push masuk dan badge bertambah | Lulus (badge 1 → 2) |
| 6 | Buka notifikasi dari Kotak Masuk | Detail tampil dan status menjadi dibaca | Lulus |
| 7 | Kirim notifikasi bergambar | Gambar tampil di Inbox, Detail, Dashboard | Lulus (tray, inbox, detail) |
| 8 | Geser notifikasi ke kiri | Notifikasi hilang dari Kotak Masuk | Belum dites |
| 9 | Pilih prodi dari dropdown | Profil tersimpan dengan prodi valid | Belum dites |
| 10 | Matikan backend lalu refresh Inbox | Error dan tombol Coba lagi tampil | Lulus (lihat catatan) |
| 11 | Logout | Device hilang dari Web Admin | Lulus (device id 8 terhapus) |
| 12 | Jalankan `flutter test` | Unit test model lulus | Lulus (13 Des 2026, 3 test) |
| 13 | Web Admin → Beberapa device, pilih 3 emulator | `device_count` 3 dan push masuk ke 3 device | Lulus (sent 3, gagal 0) |
| 14 | Kirim tanpa memilih device | Web admin menolak dan API mengembalikan 422 | Lulus |
| 15 | Tiga emulator membuka Kotak Masuk | Notifikasi yang sama tampil di ketiganya | Lulus |

Dokumentasi langkah pengujian multi-device:
[`docs/pengujian/PENGUJIAN-MULTI-DEVICE.md`](docs/pengujian/PENGUJIAN-MULTI-DEVICE.md)

### Bukti Screenshot Pengujian

Dashboard di 3 emulator:

![Dashboard 3 emulator](docs/pengujian/gambar/01-dashboard-3-emulator.png)

Notifikasi bergambar di notification tray 3 emulator:

![Notifikasi bergambar 3 emulator](docs/pengujian/gambar/02-notifikasi-bergambar-3-emulator.png)

Kotak Masuk di 3 emulator:

![Kotak masuk 3 emulator](docs/pengujian/gambar/03-inbox-3-emulator.png)

Detail notifikasi:

![Detail notifikasi](docs/pengujian/gambar/04-detail-notifikasi.png)

## Perubahan Terakhir

### mobile8 (branch `Tugas`)

- [`968d6b74`](https://github.com/Rafreaks06/mobile8/commit/968d6b7408393ae4c2e472768ffa5403790baf4f)
  — notifikasi bergambar di tray (`BigPictureStyle`, unduh gambar
  dicoba ulang 3 kali) dan bukti uji 3 emulator
- [`70a55842`](https://github.com/Rafreaks06/mobile8/commit/70a55842f31bf22d221693cd27cc1e79a3f004f3)
  — perbaiki build FCM 16 dan uji multi-device
- [`5ef19261`](https://github.com/Rafreaks06/mobile8/commit/5ef19261c5c58e58c63f8b10f08f2dd0b6b9ff89)
  — Materi 9: README dan hasil pengujian

Riwayat lengkap:
https://github.com/Rafreaks06/mobile8/commits/Tugas/

### notification_api (branch `main`)

- [`8670e079`](https://github.com/Rafreaks06/notification_api/commit/8670e079)
  — cegah error 500 duplicate `firebase_uid` saat login bersamaan
- [`4ad0eabe`](https://github.com/Rafreaks06/notification_api/commit/4ad0eabe)
  — kirim notifikasi ke beberapa device dan lengkapi dokumentasi
- [`24e3d369`](https://github.com/Rafreaks06/notification_api/commit/24e3d369)
  — Latihan 9: endpoint hapus notifikasi dan daftar prodi

Riwayat lengkap:
https://github.com/Rafreaks06/notification_api/commits/main/

## Catatan

- `DashboardScreen` adalah pengganti `UserInfoScreen`; file lama sudah dihapus.
- `FcmTokenCard` masih menyimpan token ke Firestore untuk kebutuhan
  tugas sebelumnya.
- `usesCleartextTraffic` hanya untuk backend lokal HTTP. Aplikasi
  produksi sebaiknya memakai HTTPS.

