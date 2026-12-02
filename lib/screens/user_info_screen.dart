import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:mobile8/fcm_token_card.dart';
import 'package:mobile8/notification_service.dart';

class UserInfoScreen extends StatefulWidget {
  final User user;

  const UserInfoScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  bool _isSubscribed = true; // aplikasi sudah auto-subscribe topic 'kelas' saat start

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _subscribe() async {
    await FirebaseMessaging.instance.subscribeToTopic('kelas');
    setState(() {
      _isSubscribed = true;
    });
  }

  Future<void> _unsubscribe() async {
    await FirebaseMessaging.instance.unsubscribeFromTopic('kelas');
    setState(() {
      _isSubscribed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard User'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.account_circle, size: 100, color: Colors.blue),
                const SizedBox(height: 24),
                const Text(
                  'Login Berhasil!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('UID: ${widget.user.uid}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text('Email: ${widget.user.email ?? "Tidak ada email"}'),
                        const SizedBox(height: 8),
                        Text('Email Terverifikasi: ${widget.user.emailVerified ? "Ya" : "Tidak"}'),
                        const SizedBox(height: 8),
                        Text('Terakhir Login: ${widget.user.metadata.lastSignInTime.toString()}'),
                        const SizedBox(height: 16),
                        // Gambar notifikasi terakhir, di atas kartu FCM Token.
                        // Muncul saat server Python kirim notifikasi bergambar.
                        ValueListenableBuilder<String?>(
                          valueListenable: latestNotificationImage,
                          builder: (context, imageUrl, _) {
                            if (imageUrl == null || imageUrl.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Column(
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
                                      loadingBuilder:
                                          (context, child, loadingProgress) {
                                        if (loadingProgress == null) {
                                          return child;
                                        }
                                        return const Center(
                                          child: Padding(
                                            padding: EdgeInsets.all(16.0),
                                            child: CircularProgressIndicator(),
                                          ),
                                        );
                                      },
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return const Text(
                                            'Gambar tidak bisa dimuat');
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            );
                          },
                        ),
                        const FcmTokenCard(), // Menampilkan FCM Token
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Status topic kelas: ${_isSubscribed ? 'Berlangganan' : 'Berhenti berlangganan'}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _subscribe,
                      child: const Text('Subscribe Topic Kelas'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _unsubscribe,
                      child: const Text('Unsubscribe Topic Kelas'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
