/// Model data tempat kos sesuai skema tabel `public.kos`.
class KosModel {
  const KosModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.type,
    required this.monthlyPrice,
    required this.city,
    required this.district,
    required this.address,
    required this.description,
    required this.facilities,
    required this.contactPhone,
    required this.availableRooms,
    required this.status,
    required this.photoUrls,
    this.deletedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String type;
  final int monthlyPrice;
  final String city;
  final String district;
  final String address;
  final String description;
  final List<String> facilities;
  final String contactPhone;
  final int availableRooms;
  final String status;
  final List<String> photoUrls;
  final DateTime? deletedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Mengembalikan `true` jika kos aktif dan boleh tampil ke Seeker.
  bool get isActiveForSeeker =>
      deletedAt == null && (status == 'tersedia' || status == 'penuh');

  bool get isFull => status == 'penuh';

  String get statusLabel {
    switch (status) {
      case 'penuh':
        return 'Penuh';
      case 'nonaktif':
        return 'Nonaktif';
      default:
        return 'Tersedia';
    }
  }

  String get typeLabel {
    switch (type) {
      case 'putra':
        return 'Putra';
      case 'putri':
        return 'Putri';
      default:
        return 'Campur';
    }
  }

  String get formattedMonthlyPrice => 'Rp ${_formatThousands(monthlyPrice)}/bln';

  factory KosModel.fromJson(Map<String, dynamic> json) {
    return KosModel(
      id: (json['id'] ?? '').toString(),
      ownerId: (json['owner_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'campur').toString(),
      monthlyPrice: (json['monthly_price'] as num?)?.toInt() ?? 0,
      city: (json['city'] ?? '').toString(),
      district: (json['district'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      facilities: _toStringList(json['facilities']),
      contactPhone: (json['contact_phone'] ?? '').toString(),
      availableRooms: (json['available_rooms'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'tersedia').toString(),
      photoUrls: _toStringList(json['photo_urls']),
      deletedAt: _toDateTime(json['deleted_at']),
      createdAt: _toDateTime(json['created_at']),
      updatedAt: _toDateTime(json['updated_at']),
    );
  }

  static List<String> _toStringList(dynamic value) {
    if (value is List) {
      return value.map((item) => item.toString()).toList();
    }
    return const [];
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value.toString());
  }

  static String _formatThousands(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }
}
