# mobile8 — Flutter + Firebase + REST API

Aplikasi Flutter Materi 9 yang terhubung ke backend
`notification_api` (Flask + MySQL + Web Admin).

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
- Subscribe/unsubscribe topic `kelas`
- Logout menghapus device dari backend sebelum sign out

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
    user_info_screen.dart        # lama, sudah tidak dipakai Dashboard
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
| 1 | Login di aplikasi | Dashboard tampil | Belum dites |
| 2 | Web Admin -> Data User | User muncul dengan 1 device | Belum dites |
| 3 | Web Admin -> Device | Device Android muncul | Belum dites |
| 4 | Ubah NIM, prodi, angkatan lalu simpan | Dashboard dan Web Admin berubah | Belum dites |
| 5 | Kirim notifikasi dari Web Admin | Push masuk dan badge bertambah | Belum dites |
| 6 | Buka notifikasi dari Kotak Masuk | Detail tampil dan status menjadi dibaca | Belum dites |
| 7 | Kirim notifikasi bergambar | Gambar tampil di Inbox, Detail, Dashboard | Belum dites |
| 8 | Geser notifikasi ke kiri | Notifikasi hilang dari Kotak Masuk | Belum dites |
| 9 | Pilih prodi dari dropdown | Profil tersimpan dengan prodi valid | Belum dites |
| 10 | Matikan backend lalu refresh Inbox | Error dan tombol Coba lagi tampil | Belum dites |
| 11 | Logout | Device hilang dari Web Admin | Belum dites |
| 12 | Jalankan `flutter test` | Unit test model lulus | Belum dites |

## Catatan

- `UserInfoScreen` lama masih ada di repo tetapi sudah tidak dipakai;
  Dashboard adalah layar setelah login.
- `FcmTokenCard` masih menyimpan token ke Firestore untuk kebutuhan
  tugas sebelumnya.
- `usesCleartextTraffic` hanya untuk backend lokal HTTP. Aplikasi
  produksi sebaiknya memakai HTTPS.
