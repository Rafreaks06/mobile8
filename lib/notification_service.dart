import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mobile8/api/api_service.dart';
import 'package:mobile8/firebase_options.dart';
import 'package:mobile8/notification_detail_screen.dart';
import 'package:mobile8/screens/chat_room_screen.dart';

/// Kunci global Navigator, supaya kita bisa pindah halaman
/// dari luar widget (misalnya saat notifikasi di-klik).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Gambar dari notifikasi terakhir (diisi saat pesan FCM diterima).
/// Home menampilkan gambar ini di atas kartu FCM Token.
final ValueNotifier<String?> latestNotificationImage =
    ValueNotifier<String?>(null);

/// HANDLER BACKGROUND / TERMINATED
/// - Wajib fungsi top-level (di luar class).
/// - Wajib diberi @pragma('vm:entry-point') agar tidak dibuang saat build release.
/// - Dipanggil saat pesan masuk ketika aplikasi di background / mati.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] Pesan BACKGROUND: ${message.messageId}');
  debugPrint('[FCM] Data: ${message.data}');
  // Catatan: notifikasi di system tray sudah ditampilkan otomatis oleh
  // Android jika payload memiliki bagian "notification".
}

class NotificationService {
  NotificationService._();

  /// Status langganan topic "kelas" yang terakhir diketahui.
  /// Dipakai Dashboard agar tombol tidak menampilkan status yang salah.
  static bool isSubscribedToKelas = true;

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  /// Siaran "ada pesan baru saat aplikasi dibuka".
  /// Dashboard mendengarkan stream ini untuk memperbarui badge.
  static final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();

  static Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundController.stream;

  /// Ambil FCM token HP ini untuk didaftarkan ke backend.
  static Future<String?> getToken() async {
    try {
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
      return null;
    }
  }

  /// Channel Android (Android 8+ wajib punya channel).
  /// ID ini HARUS sama dengan yang ada di AndroidManifest.xml
  /// dan di payload Postman ("channel_id").
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel', // id
    'Notifikasi Penting', // nama yang terlihat di pengaturan HP
    description: 'Channel untuk notifikasi dari Firebase Cloud Messaging',
    importance: Importance.max,
  );

  static Future<void> init() async {
    // 1. Minta izin notifikasi (Android 13+ akan muncul dialog izin)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] Status izin: ${settings.authorizationStatus}');

    // 2. Inisialisasi flutter_local_notifications + buat channel
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _localNotif.initialize(
      settings: const InitializationSettings(android: androidInit),
      // Dipanggil saat notifikasi LOKAL (foreground) di-klik
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _openDetail(jsonDecode(response.payload!) as Map<String, dynamic>);
        }
      },
    );
    await _localNotif
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    // 3. Ambil FCM Token (alamat tujuan notifikasi untuk device ini).
    // Nilai token tidak dicetak ke log.
    await getToken();

    // ignore: deprecated_member_use
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] Token diperbarui');
      if (FirebaseAuth.instance.currentUser == null) return;
      try {
        await ApiService.registerDevice(newToken);
      } on ApiException catch (e) {
        debugPrint('[API] Gagal memperbarui token: $e');
      }
    });

    // 4. Subscribe ke topic "kelas" (untuk kirim ke banyak device sekaligus)
    try {
      await _messaging.subscribeToTopic('kelas');
      isSubscribedToKelas = true;
    } catch (e) {
      isSubscribedToKelas = false;
      debugPrint('[FCM] Gagal subscribe topic kelas: $e');
    }

    // 5. FOREGROUND: pesan masuk saat aplikasi sedang dibuka
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // 6. BACKGROUND -> klik notifikasi -> aplikasi kembali terbuka
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM] Dibuka dari BACKGROUND');
      _openDetail(_messageToMap(message));
    });

    // 7. TERMINATED -> klik notifikasi -> aplikasi dijalankan dari awal
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('[FCM] Dibuka dari kondisi MATI (terminated)');
      _openDetail(_messageToMap(initialMessage));
    }

    // 8. (Tambahan) Aplikasi dibuka dari notifikasi LOKAL saat app sudah mati
    final launchDetails = await _localNotif.getNotificationAppLaunchDetails();
    final payload = launchDetails?.notificationResponse?.payload;
    if ((launchDetails?.didNotificationLaunchApp ?? false) && payload != null) {
      _openDetail(jsonDecode(payload) as Map<String, dynamic>);
    }
  }

  /// Menampilkan notifikasi saat aplikasi di FOREGROUND.
  /// Unduh gambar notifikasi supaya bisa ditampilkan di system tray.
  /// Android tidak bisa memuat URL langsung, jadi byte-nya diunduh dulu.
  /// Dicoba beberapa kali karena jaringan emulator kadang gagal sesaat.
  static Future<Uint8List?> _downloadImage(
    String url, {
    int maxAttempts = 3,
  }) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 20));
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          return response.bodyBytes;
        }
        debugPrint(
          '[FCM] Gambar gagal diunduh (status ${response.statusCode}), '
          'percobaan $attempt/$maxAttempts',
        );
      } catch (e) {
        debugPrint(
          '[FCM] Gambar gagal diunduh: $e (percobaan $attempt/$maxAttempts)',
        );
      }
      if (attempt < maxAttempts) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    return null;
  }

  /// Android TIDAK menampilkan notifikasi FCM secara otomatis
  /// jika aplikasi sedang dibuka, jadi kita tampilkan sendiri.
  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    debugPrint('[FCM] Pesan FOREGROUND: ${message.notification?.title}');
    _foregroundController.add(message);
    final notification = message.notification;
    if (notification == null) return; // contoh: chat_read (data-only, tanpa pop-up)

    // [Materi 10] Pesan dari chat yang SEDANG DIBUKA → tidak perlu pop-up,
    // ruang chat sudah memperbarui dirinya lewat stream di atas.
    final isChat = message.data['type'] == 'chat';
    if (isChat && message.data['chat_id'] == '${ChatRoomScreen.activeChatId}') return;

    // Simpan gambar notifikasi supaya langsung muncul di Home.
    // Sejak firebase_messaging 16, gambar ada di properti per-platform.
    final imageUrl =
        notification.android?.imageUrl ?? notification.apple?.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      latestNotificationImage.value = imageUrl;
    }

    // Unduh gambar agar notifikasi tampil sebagai kartu bergambar
    // (bukan teks polos) di notification tray.
    Uint8List? imageBytes;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      imageBytes = await _downloadImage(imageUrl);
    }

    final bigPicture = imageBytes == null
        ? null
        : BigPictureStyleInformation(
            ByteArrayAndroidBitmap(imageBytes),
            contentTitle: notification.title,
            summaryText: notification.body,
            hideExpandedLargeIcon: true,
          );

    await _localNotif.show(
      // [Materi 10] id sama per chat → notifikasi chat yang sama saling menggantikan
      id: isChat
          ? 100000 + (int.tryParse('${message.data['chat_id']}') ?? 0)
          : notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          styleInformation: bigPicture,
        ),
      ),
      payload: jsonEncode(_messageToMap(message)),
    );
  }

  /// Gabungkan title, body, gambar, dan data menjadi satu Map.
  static Map<String, dynamic> _messageToMap(RemoteMessage message) {
    return {
      'title': message.notification?.title ?? '-',
      'body': message.notification?.body ?? '-',
      ...message.data,
      'image': message.notification?.android?.imageUrl ??
          message.notification?.apple?.imageUrl,
    };
  }

  /// Buka halaman detail notifikasi.
  /// [Materi 10] Notifikasi chat (type = "chat") membuka RUANG CHAT.
  static void _openDetail(Map<String, dynamic> data) {
    // Ingat gambar notifikasi supaya tampil juga di Home.
    final image = data['image'];
    if (image is String && image.isNotEmpty) {
      latestNotificationImage.value = image;
    }

    void push() {
      final Widget page;
      final chatId =
          data['type'] == 'chat' ? int.tryParse('${data['chat_id']}') : null;
      if (chatId != null) {
        if (ChatRoomScreen.activeChatId == chatId) return; // sudah terbuka
        page = ChatRoomScreen(
          chatId: chatId,
          title: '${data['chat_title'] ?? data['title'] ?? 'Chat'}',
          avatarSeed: int.tryParse('${data['sender_id']}') ?? chatId,
        );
      } else {
        page = NotificationDetailScreen(data: data);
      }
      navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => page));
    }

    // Jika Navigator belum siap (aplikasi baru start), tunggu frame pertama.
    if (navigatorKey.currentState != null) {
      push();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => push());
    }
  }
}
