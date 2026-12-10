import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile8/api/api_service.dart';

/// Halaman yang dibuka ketika notifikasi di-klik,
/// dari push notification maupun dari Kotak Masuk.
class NotificationDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const NotificationDetailScreen({super.key, required this.data});

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  /// Backend mengirim notification_id di data payload FCM.
  /// Jika ada, beri tahu backend bahwa notifikasi ini sudah dibaca.
  Future<void> _markAsRead() async {
    final id = int.tryParse(widget.data['notification_id']?.toString() ?? '');
    if (id == null) return;

    // Saat aplikasi dibuka dari kondisi mati, sesi Firebase mungkin
    // belum pulih. Tunggu sebentar sampai user tersedia.
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance
          .authStateChanges()
          .firstWhere((user) => user != null)
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
    }

    try {
      await ApiService.markAsRead(id);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal menandai dibaca: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final image = data['image']?.toString() ?? data['image_url']?.toString();
    final extraData = Map<String, dynamic>.from(data)
      ..remove('title')
      ..remove('body')
      ..remove('image')
      ..remove('image_url')
      ..remove('notification_id');

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Notifikasi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Icon(
            data['kategori'] == 'promo'
                ? Icons.shopping_cart
                : Icons.notifications_active,
            size: 80,
            color: Colors.orange,
          ),
          const SizedBox(height: 16),
          Text(
            data['title']?.toString() ?? '-',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            data['body']?.toString() ?? '-',
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          if (image != null && image.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Text(
                    'Gambar tidak bisa dimuat',
                    textAlign: TextAlign.center,
                  );
                },
              ),
            ),
          ],
          const Divider(height: 32),
          const Text(
            'Data tambahan (data payload):',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (extraData.isEmpty) const Text('Tidak ada data tambahan.'),
          ...extraData.entries.map(
            (entry) => Card(
              child: ListTile(
                title: Text(entry.key),
                subtitle: Text(entry.value.toString()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
