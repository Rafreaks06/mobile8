# Tugas FCM — mobile8

Tugas FCM (Materi 9 §12): notifikasi push Firebase di Flutter + backend Python pengirim.
Branch `Tugas`, Firebase projectraf (`projectraf-a8d78`).

## Fitur

- Backend Python pengirim notifikasi (via token, topic, atau UID)
- Ikon detail jadi keranjang kalau data `kategori == 'promo'`
- Tombol Subscribe / Unsubscribe topic `kelas`
- Token FCM disimpan ke Firestore `users/{uid}`
- Gambar di notifikasi lewat field `image`

## Struktur

```
backend/
  app.py                  # server Flask pengirim FCM
  requirements.txt        # flask, google-auth, requests, firebase-admin
  templates/
    index.html            # form kirim notifikasi
lib/
  main.dart               # onBackgroundMessage, NotificationService.init()
  notification_service.dart
  notification_detail_screen.dart
  fcm_token_card.dart
  screens/
    user_info_screen.dart # dashboard + tombol subscribe/unsubscribe
```

## Cara Menjalankan

Backend (butuh Python 3.10+):

```bash
cd backend
pip install -r requirements.txt
python app.py
```

Buka `http://localhost:5000`. Butuh `backend/service-account.json` (jangan di-commit).

Aplikasi (Android):

```bash
git pull
flutter pub get
flutter run
```

## Catatan

- Key service-account lama harus dirotasi sebelum pengujian (sempat terpapar saat push tahap 1).
- Database Firestore rencananya dihapus setelah tugas selesai.
