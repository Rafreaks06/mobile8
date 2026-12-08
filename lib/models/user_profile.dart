/// Model data user dari backend (tabel `users` di MySQL).
class UserProfile {
  final int id;
  final String email;
  final String? name;
  final String? nim;
  final String? prodi;
  final int? angkatan;
  final String? phone;
  final String? photoUrl;
  final String role;
  final DateTime? lastLoginAt;

  const UserProfile({
    required this.id,
    required this.email,
    this.name,
    this.nim,
    this.prodi,
    this.angkatan,
    this.phone,
    this.photoUrl,
    required this.role,
    this.lastLoginAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] as num).toInt(),
      email: json['email']?.toString() ?? '',
      name: json['name'] as String?,
      nim: json['nim'] as String?,
      prodi: json['prodi'] as String?,
      angkatan: (json['angkatan'] as num?)?.toInt(),
      phone: json['phone'] as String?,
      photoUrl: json['photo_url'] as String?,
      role: json['role'] as String? ?? 'mahasiswa',
      lastLoginAt: json['last_login_at'] == null
          ? null
          : DateTime.tryParse(json['last_login_at'].toString()),
    );
  }

  /// Profil dianggap lengkap jika NIM dan program studi sudah diisi.
  bool get isComplete =>
      (nim?.trim().isNotEmpty ?? false) &&
      (prodi?.trim().isNotEmpty ?? false);

  String get displayName {
    final value = name?.trim();
    return (value == null || value.isEmpty) ? email : value;
  }
}
