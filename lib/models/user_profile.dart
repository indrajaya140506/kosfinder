/// Peran tetap pengguna sesuai tabel `public.profiles`.
enum UserRole {
  seeker,
  owner;

  String get value => name;

  static UserRole fromValue(String value) {
    for (final role in UserRole.values) {
      if (role.value == value) {
        return role;
      }
    }
    throw FormatException('Peran pengguna tidak valid: $value');
  }
}

/// Profil pengguna yang dimuat dari tabel `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.role,
    this.phone,
    this.createdAt,
  });

  final String id;
  final String fullName;
  final UserRole role;
  final String? phone;
  final DateTime? createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    if (id.isEmpty) {
      throw const FormatException('ID profil pengguna tidak ditemukan.');
    }

    return UserProfile(
      id: id,
      fullName: (json['full_name'] ?? '').toString(),
      role: UserRole.fromValue((json['role'] ?? '').toString()),
      phone: json['phone']?.toString(),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value.toString());
  }
}
