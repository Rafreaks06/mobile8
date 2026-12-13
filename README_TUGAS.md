# Tugas Materi 9 — Flutter Memakai REST API

Branch `Tugas`, Firebase projectraf (`projectraf-a8d78`), backend
`notification_api`.

## Yang Dikerjakan

- Package `http`, izin INTERNET, dan cleartext untuk backend lokal
- `ApiConfig` dengan `--dart-define=API_BASE_URL`
- Model `UserProfile` dan `AppNotification` beserta unit test
- `ApiService` dengan Firebase ID Token sebagai Bearer token
- Dashboard menggantikan UserInfoScreen
- Halaman Profil dan Kotak Masuk
- Detail notifikasi menandai status dibaca ke backend
- Latihan A: gambar notifikasi di Inbox dan Detail
- Latihan B: hapus notifikasi dari Kotak Masuk
- Latihan C: dropdown program studi dari `/api/prodi-list`
- Sinkronisasi token FCM saat token berubah
- Subscribe/unsubscribe topic `kelas` dan gambar home dipertahankan
- Fitur tambahan: kirim notifikasi ke beberapa device terpilih dari web admin
  (`target_type: "devices"`), tanpa menempel token FCM di browser

## Cara Menjalankan

Backend:

```bash
cd notification_api
python app.py
```

Aplikasi emulator:

```bash
flutter pub get
flutter run
```

Aplikasi HP fisik atau ngrok:

```bash
flutter run --dart-define=API_BASE_URL=https://ALAMAT-NGROK/api
```

Ganti `ALAMAT-NGROK` dengan alamat tunnel yang sedang aktif dan pastikan
diakhiri `/api`.

## Checklist Pengujian

- [ ] Login dan Dashboard tampil
- [ ] User serta device muncul di Web Admin
- [ ] Profil bisa diubah dan terlihat di Web Admin
- [ ] Push foreground, background, dan terminated masuk
- [ ] Badge Kotak Masuk bertambah dan berkurang setelah dibaca
- [ ] Gambar tampil di Inbox, Detail, dan Dashboard
- [ ] Geser kiri menghapus notifikasi dari Kotak Masuk
- [ ] Dropdown prodi terisi dari backend
- [ ] Logout menghapus device dari backend
- [ ] Kirim ke 3 device terpilih dari web admin
- [ ] Tiga emulator menerima notifikasi yang sama
- [ ] `flutter test` lulus

## Dokumentasi Pengujian

Langkah lengkap dan daftar screenshot ada di
[`docs/pengujian/PENGUJIAN-MULTI-DEVICE.md`](docs/pengujian/PENGUJIAN-MULTI-DEVICE.md).

## Catatan

- Hasil pengujian belum diklaim sebelum checklist di atas dijalankan.
- Jangan commit `.env`, `service-account.json`, API key, token, atau
  alamat ngrok pribadi.
- `lib/screens/user_info_screen.dart` sudah dihapus karena Dashboard
  menggantikannya.
