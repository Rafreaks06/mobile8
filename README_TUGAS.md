# Tugas FCM — mobile8 (Materi 9 §12)

Proyek: Flutter + Firebase (project **projectraf**, ID `projectraf-a8d78`).
Branch: **`Tugas`** (dibuat dari `pertemuan9`). Repo: `Rafreaks06/mobile8`.
Tugas: Latihan 1–4 (§12) — ikon promo, tombol subscribe/unsubscribe topic `kelas`,
gambar di notifikasi, simpan token ke Firestore — + backend pengirim FCM.

## Yang dikerjakan

| Tahap | Commit | Isi |
|-------|--------|-----|
| 1 | `650feecc` | Backend Python pengirim FCM (`backend/`): Flask + form kirim (token/topic, judul, isi, gambar, data). Perbaikan susulan `684473dc`: isi 3 file backend yang sempat kosong (0 byte). |
| 2 | `5370013b` | Rapikan `main.dart` (import benar, `onBackgroundMessage`, `NotificationService.init()`, `navigatorKey`) + rename `fcm_token.card.dart` → `fcm_token_card.dart`. |
| 3 | `5db45210` | Ikon detail jadi keranjang kalau data `kategori == 'promo'` (Latihan 1). "Promo" hanya contoh nilai data — aplikasi ini bukan aplikasi belanja. |
| 4a | `619c156f` | Tombol Subscribe topic `kelas` + teks status (Latihan 2). |
| 4b | `b9bb3585` | Tombol Unsubscribe topic `kelas` (Latihan 2). |
| 5 | `fa5b5017` | Simpan FCM token ke Firestore `users/{uid}` (`fcmToken` + `updatedAt`), tambah `cloud_firestore: ^5.6.0` (Latihan 4). |
| 6 | `ff74c15b` | Backend kirim berdasarkan UID: baca token dari `users/{uid}` pakai `firebase-admin`, tambah `firebase-admin>=6.0` + pilihan "Berdasarkan UID" di form. |
| 7 | (commit ini) | README tugas + hasil pengujian. |

## Cara menjalankan

Backend (di laptop, folder `backend/`):

```bash
cd backend
pip install -r requirements.txt
python app.py
```

Buka `http://localhost:5000`. Butuh file `backend/service-account.json`
(key hasil rotasi — jangan pernah di-commit).

Aplikasi Flutter (di HP Android via laptop):

```bash
git pull
flutter pub get
flutter run
```

Tidak perlu VAPID key / `web/firebase-messaging-sw.js` — pengujian hanya di Android.

## Hasil pengujian

| # | Tes | Hasil |
|---|-----|-------|
| 1 | Ikon promo (Latihan 1) — kirim data `"kategori": "promo"`, ketuk notifikasi | [BELUM DITES] |
| 2 | Unsubscribe topic (Latihan 2) — tekan Unsubscribe, kirim ke topic `kelas` | [BELUM DITES] — HP tidak boleh terima |
| 3 | Subscribe lagi (Latihan 2) — tekan Subscribe, kirim ulang ke topic `kelas` | [BELUM DITES] — HP harus terima |
| 4 | Gambar di notifikasi (Latihan 3) — kirim `"image": "https://picsum.photos/600/300"` saat background | [BELUM DITES] |
| 5 | Simpan token (Latihan 4) — login di HP, cek Firestore `users/{uid}` | [BELUM DITES] — field `fcmToken` harus terisi |
| 6 | Kirim via UID (tahap 6) — dari backend, pilih "Berdasarkan UID", isi UID | [BELUM DITES] — HP harus terima |
| 7a | Foreground — kirim saat aplikasi dibuka | [BELUM DITES] |
| 7b | Background — kirim saat aplikasi di latar belakang | [BELUM DITES] |
| 7c | Terminated — kirim saat aplikasi ditutup, ketuk notifikasi | [BELUM DITES] |

## Catatan

- Key service-account pertama sempat terpapar saat push tahap 1 ditolak GitHub
  push protection (GH013) — key lama harus dirotasi sebelum pengujian tahap 6–7.
- Setelah tugas selesai, database Firestore rencananya dihapus.
- Backend hanya jalan di `localhost` (tanpa login) — jangan di-deploy apa adanya.
