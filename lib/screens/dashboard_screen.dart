import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:mobile8/api/api_service.dart';
import 'package:mobile8/fcm_token_card.dart';
import 'package:mobile8/models/user_profile.dart';
import 'package:mobile8/notification_service.dart';
import 'package:mobile8/screens/inbox_screen.dart';
import 'package:mobile8/screens/profile_screen.dart';

/// Dashboard setelah login, pengganti UserInfoScreen.
///
/// Saat dibuka:
/// 1. POST /api/me/login -> user tercatat di MySQL
/// 2. POST /api/me/devices -> FCM token HP ini didaftarkan
/// 3. GET /api/me/notifications?unread=1 -> jumlah belum dibaca
class DashboardScreen extends StatefulWidget {
  final User user;

  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<UserProfile> _profileFuture;
  int _unread = 0;
  StreamSubscription<RemoteMessage>? _messageSub;
  bool _isSubscribed = NotificationService.isSubscribedToKelas;
  bool _topicBusy = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _syncWithBackend();
    _messageSub = NotificationService.onForegroundMessage.listen(
      (_) => _loadUnread(),
    );
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    super.dispose();
  }

  Future<UserProfile> _syncWithBackend() async {
    final profile = await ApiService.login();

    // Gagal mendaftarkan device tidak membuat seluruh Dashboard error.
    try {
      final token = await NotificationService.getToken();
      if (token != null) await ApiService.registerDevice(token);
    } catch (e) {
      debugPrint('[API] Gagal mendaftarkan device: $e');
    }

    _loadUnread();
    return profile;
  }

  Future<void> _loadUnread() async {
    try {
      final page = await ApiService.getNotifications(unreadOnly: true);
      if (mounted) setState(() => _unread = page.unreadCount);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal memuat jumlah belum dibaca: $e');
    }
  }

  void _retry() {
    setState(() => _profileFuture = _syncWithBackend());
  }

  Future<void> _openProfile(UserProfile profile) async {
    final updated = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(profile: profile)),
    );
    if (updated != null && mounted) {
      setState(() => _profileFuture = Future.value(updated));
    }
  }

  Future<void> _openInbox() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InboxScreen()),
    );
    if (mounted) await _loadUnread();
  }

  Future<void> _logout() async {
    // Hapus device sebelum signOut karena request backend butuh ID token.
    try {
      final token = await NotificationService.getToken();
      if (token != null) await ApiService.unregisterDevice(token);
    } catch (e) {
      debugPrint('[API] Gagal menghapus device: $e');
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _setTopicSubscription(bool subscribe) async {
    if (_topicBusy) return;
    setState(() => _topicBusy = true);
    try {
      if (subscribe) {
        await FirebaseMessaging.instance.subscribeToTopic('kelas');
      } else {
        await FirebaseMessaging.instance.unsubscribeFromTopic('kelas');
      }
      NotificationService.isSubscribedToKelas = subscribe;
      if (mounted) setState(() => _isSubscribed = subscribe);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah topic kelas: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _topicBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Kotak Masuk',
            onPressed: _openInbox,
            icon: Badge(
              isLabelVisible: _unread > 0,
              label: Text('$_unread'),
              child: const Icon(Icons.notifications),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          return _buildProfile(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildProfile(UserProfile profile) {
    final photo = profile.photoUrl ?? widget.user.photoURL;
    final initial = profile.displayName.trim().isEmpty
        ? '?'
        : profile.displayName.trim()[0].toUpperCase();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 48,
            backgroundImage: photo != null ? NetworkImage(photo) : null,
            child: photo == null
                ? Text(initial, style: const TextStyle(fontSize: 36))
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          profile.displayName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(profile.email, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        if (!profile.isComplete)
          Card(
            color: Colors.orange.shade50,
            child: ListTile(
              leading: const Icon(Icons.info, color: Colors.orange),
              title: const Text('Lengkapi profil Anda'),
              subtitle: const Text('NIM dan Program Studi belum diisi'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openProfile(profile),
            ),
          ),
        Card(
          elevation: 2,
          child: Column(
            children: [
              _row('NIM', profile.nim),
              _row('Program Studi', profile.prodi),
              _row('Angkatan', profile.angkatan?.toString()),
              _row('No. HP', profile.phone),
              _row('Role', profile.role),
              ListTile(
                trailing: const Icon(Icons.edit),
                title: const Text('Ubah profil'),
                onTap: () => _openProfile(profile),
              ),
            ],
          ),
        ),
        Card(
          elevation: 2,
          child: ListTile(
            leading: const Icon(Icons.inbox),
            title: const Text('Kotak Masuk'),
            subtitle: Text(
              _unread > 0 ? '$_unread belum dibaca' : 'Semua sudah dibaca',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openInbox,
          ),
        ),
        const SizedBox(height: 8),
        _latestImage(),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status topic kelas: '
                  '${_isSubscribed ? 'Berlangganan' : 'Berhenti berlangganan'}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: _topicBusy
                          ? null
                          : () => _setTopicSubscription(true),
                      child: const Text('Subscribe Topic Kelas'),
                    ),
                    OutlinedButton(
                      onPressed: _topicBusy
                          ? null
                          : () => _setTopicSubscription(false),
                      child: const Text('Unsubscribe Topic Kelas'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const ExpansionTile(
          title: Text('Info teknis: FCM Token'),
          children: [FcmTokenCard()],
        ),
      ],
    );
  }

  Widget _latestImage() {
    return ValueListenableBuilder<String?>(
      valueListenable: latestNotificationImage,
      builder: (context, imageUrl, _) {
        if (imageUrl == null || imageUrl.isEmpty) {
          return const SizedBox.shrink();
        }
        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gambar notifikasi terakhir:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Text('Gambar tidak bisa dimuat');
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _row(String label, String? value) => ListTile(
        dense: true,
        title: Text(label, style: const TextStyle(color: Colors.grey)),
        trailing: Text(value ?? '-', style: const TextStyle(fontSize: 15)),
      );
}
