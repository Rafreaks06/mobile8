/// Alamat backend API (notification_api).
///
/// - Emulator Android : http://10.0.2.2:5000/api
///   (10.0.2.2 adalah alamat localhost laptop dari emulator)
/// - HP fisik          : http://IP-LAPTOP:5000/api
/// - Lewat ngrok       : https://ALAMAT-NGROK/api
///
/// Alamat bisa diganti saat menjalankan aplikasi, contoh:
/// flutter run --dart-define=API_BASE_URL=https://ALAMAT-NGROK/api
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );

  /// Batas waktu menunggu respons server.
  static const Duration timeout = Duration(seconds: 15);
}
