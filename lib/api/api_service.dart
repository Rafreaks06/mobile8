import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mobile8/api/api_config.dart';
import 'package:mobile8/models/app_notification.dart';
import 'package:mobile8/models/user_profile.dart';

/// Error dari API, berisi pesan yang siap ditampilkan ke user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Error per field dari server, contoh {"nim": "NIM sudah terdaftar"}.
  final Map<String, String> fieldErrors;

  ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}

/// Semua komunikasi aplikasi dengan backend ada di sini.
/// Screen tidak memanggil http langsung, cukup memanggil ApiService.
class ApiService {
  ApiService._();

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (!auth) return headers;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw ApiException('Anda belum login', statusCode: 401);
    }

    // getIdToken() memperbarui token otomatis jika sudah kedaluwarsa.
    final idToken = await user.getIdToken();
    headers['Authorization'] = 'Bearer $idToken';
    return headers;
  }

  /// Kirim request lalu kembalikan JSON respons.
  /// Melempar [ApiException] jika gagal.
  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = await _headers(auth: auth);
    final encoded = body == null ? null : jsonEncode(body);

    http.Response response;
    try {
      final Future<http.Response> request = switch (method) {
        'GET' => http.get(url, headers: headers),
        'POST' => http.post(url, headers: headers, body: encoded),
        'PUT' => http.put(url, headers: headers, body: encoded),
        'PATCH' => http.patch(url, headers: headers, body: encoded),
        'DELETE' => http.delete(url, headers: headers, body: encoded),
        _ => throw ArgumentError('Method tidak dikenal: $method'),
      };
      response = await request.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Coba lagi nanti.');
    } on http.ClientException catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server (${ApiConfig.baseUrl}).\n${e.message}',
      );
    }

    debugPrint('[API] $method $path -> ${response.statusCode}');

    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('JSON bukan object');
      }
      json = decoded;
    } on FormatException {
      throw ApiException(
        'Respons server bukan JSON (status ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (json['success'] != true) {
      final rawErrors = json['errors'];
      final errors = rawErrors is Map
          ? rawErrors.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            )
          : <String, String>{};
      throw ApiException(
        json['message']?.toString() ?? 'Terjadi kesalahan',
        statusCode: response.statusCode,
        fieldErrors: errors,
      );
    }
    return json;
  }

  /// POST /api/me/login — catat login dan ambil profil dari MySQL.
  static Future<UserProfile> login() async {
    final json = await _send('POST', '/me/login');
    return UserProfile.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// GET /api/me — profil user yang sedang login.
  static Future<UserProfile> getProfile() async {
    final json = await _send('GET', '/me');
    return UserProfile.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// PUT /api/me — ubah profil.
  static Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) async {
    final json = await _send(
      'PUT',
      '/me',
      body: {
        'name': name,
        'nim': nim,
        'prodi': prodi,
        'angkatan': angkatan,
        'phone': phone,
      },
    );
    return UserProfile.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// POST /api/me/devices — daftarkan FCM token HP ini.
  static Future<void> registerDevice(String fcmToken) async {
    await _send(
      'POST',
      '/me/devices',
      body: {
        'fcm_token': fcmToken,
        'platform': defaultTargetPlatform.name,
      },
    );
  }

  /// DELETE /api/me/devices/{token} — dipanggil saat logout.
  static Future<void> unregisterDevice(String fcmToken) async {
    await _send('DELETE', '/me/devices/${Uri.encodeComponent(fcmToken)}');
  }

  /// GET /api/me/notifications — kotak masuk.
  static Future<NotificationPage> getNotifications({
    bool unreadOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final query = Uri(queryParameters: {
      if (unreadOnly) 'unread': '1',
      'limit': '$limit',
      'offset': '$offset',
    }).query;
    final json = await _send('GET', '/me/notifications?$query');
    final list = (json['data'] as List)
        .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
        .toList();
    return NotificationPage(
      items: list,
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// PATCH /api/me/notifications/{id}/read
  static Future<void> markAsRead(int notificationId) async {
    await _send('PATCH', '/me/notifications/$notificationId/read');
  }

  /// PATCH /api/me/notifications/read-all
  static Future<void> markAllAsRead() async {
    await _send('PATCH', '/me/notifications/read-all');
  }

  /// DELETE /api/me/notifications/{id} — hapus dari kotak masuk.
  static Future<void> deleteNotification(int notificationId) async {
    await _send('DELETE', '/me/notifications/$notificationId');
  }

  /// GET /api/prodi-list — daftar prodi tetap, tanpa autentikasi.
  static Future<List<String>> getProdiList() async {
    final json = await _send('GET', '/prodi-list', auth: false);
    return (json['data'] as List).map((item) => item.toString()).toList();
  }
}
