/// Model satu notifikasi di kotak masuk (GET /api/me/notifications).
class AppNotification {
  final int id;
  final String title;
  final String body;
  final String? imageUrl;
  final Map<String, dynamic> data;
  final String targetType;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.data,
    required this.targetType,
    required this.createdAt,
    required this.isRead,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final rawRead = json['is_read'];
    return AppNotification(
      id: (json['id'] as num).toInt(),
      title: json['title']?.toString() ?? '-',
      body: json['body']?.toString() ?? '-',
      imageUrl: json['image_url'] as String?,
      data: rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{},
      targetType: json['target_type']?.toString() ?? 'user',
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
      isRead: rawRead == true || rawRead == 1,
      readAt: json['read_at'] == null
          ? null
          : DateTime.tryParse(json['read_at'].toString()),
    );
  }

  /// Format Map yang dipakai NotificationDetailScreen, sama seperti FCM.
  Map<String, dynamic> toDetailMap() => {
        'title': title,
        'body': body,
        ...data,
        if (imageUrl != null && imageUrl!.isNotEmpty) 'image': imageUrl,
        'notification_id': id.toString(),
      };
}

/// Hasil GET /api/me/notifications: daftar dan jumlah belum dibaca.
class NotificationPage {
  final List<AppNotification> items;
  final int unreadCount;

  const NotificationPage({required this.items, required this.unreadCount});
}
