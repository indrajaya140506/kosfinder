import 'dart:math';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos_model.dart';

/// Kontrak akses daftar kos aktif untuk mempermudah pengujian.
abstract class KosRepository {
  Future<List<KosModel>> fetchActiveKos();
}

abstract class OwnerKosRepository {
  Future<List<KosModel>> fetchMyKos();

  Future<KosModel> createKos(
    KosWriteData data, {
    List<XFile> photos = const [],
  });

  Future<KosModel> updateKos(
    String kosId,
    KosWriteData data, {
    required List<String> retainedPhotoUrls,
    List<XFile> newPhotos = const [],
  });

  Future<void> softDeleteKos(String kosId);
}

class KosRepositoryException implements Exception {
  const KosRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class KosWriteData {
  KosWriteData({
    required this.name,
    required this.type,
    required this.monthlyPrice,
    required this.city,
    required this.district,
    required this.address,
    required this.description,
    required Iterable<String> facilities,
    required this.contactPhone,
    required this.availableRooms,
    required this.status,
  }) : facilities = List.unmodifiable(facilities);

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

  String? get validationError {
    if (name.trim().isEmpty) return 'Nama kos wajib diisi.';
    if (!const ['putra', 'putri', 'campur'].contains(type)) {
      return 'Jenis kos tidak valid.';
    }
    if (monthlyPrice <= 0) return 'Harga bulanan harus lebih dari 0.';
    if (city.trim().isEmpty) return 'Kota wajib diisi.';
    if (district.trim().isEmpty) return 'Kecamatan wajib diisi.';
    if (address.trim().isEmpty) return 'Alamat wajib diisi.';
    if (description.trim().isEmpty) return 'Deskripsi wajib diisi.';
    if (contactPhone.trim().isEmpty) return 'Nomor telepon wajib diisi.';
    if (availableRooms < 0) {
      return 'Jumlah kamar tersedia tidak boleh negatif.';
    }
    if (!const ['tersedia', 'penuh', 'nonaktif'].contains(status)) {
      return 'Status kos tidak valid.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'type': type,
    'monthly_price': monthlyPrice,
    'city': city.trim(),
    'district': district.trim(),
    'address': address.trim(),
    'description': description.trim(),
    'facilities': facilities
        .map((facility) => facility.trim())
        .where((facility) => facility.isNotEmpty)
        .toList(),
    'contact_phone': contactPhone.trim(),
    'available_rooms': availableRooms,
    'status': status,
  };
}

class _UploadedKosPhotos {
  const _UploadedKosPhotos({required this.urls, required this.paths});

  final List<String> urls;
  final List<String> paths;
}

/// Kriteria pencarian dan filter kos aktif untuk Seeker.
class KosSearchCriteria {
  KosSearchCriteria({
    this.query = '',
    this.area,
    this.maxMonthlyPrice,
    this.type,
    Iterable<String> facilities = const [],
  }) : facilities = List.unmodifiable(facilities);

  final String query;
  final String? area;
  final int? maxMonthlyPrice;
  final String? type;
  final List<String> facilities;
}

/// Dukungan pencarian sisi server untuk repository yang dapat mengakses Supabase.
abstract class KosSearchRepository {
  Future<List<KosModel>> searchActiveKos(KosSearchCriteria criteria);
}

/// Menerapkan kriteria pencarian yang sama pada hasil lokal, termasuk test fake.
List<KosModel> filterKosByCriteria(
  Iterable<KosModel> kosList,
  KosSearchCriteria criteria,
) {
  final query = criteria.query.trim().toLowerCase();
  final area = criteria.area?.trim().toLowerCase();
  final type = criteria.type?.trim().toLowerCase();
  final facilities = criteria.facilities
      .map((facility) => facility.trim().toLowerCase())
      .where((facility) => facility.isNotEmpty)
      .toList();

  return kosList.where((kos) {
    if (!kos.isActiveForSeeker) {
      return false;
    }

    if (query.isNotEmpty &&
        ![
          kos.city,
          kos.district,
          kos.address,
        ].any((field) => field.toLowerCase().contains(query))) {
      return false;
    }

    if (area != null &&
        area.isNotEmpty &&
        kos.city.toLowerCase() != area &&
        kos.district.toLowerCase() != area) {
      return false;
    }

    if (criteria.maxMonthlyPrice != null &&
        kos.monthlyPrice > criteria.maxMonthlyPrice!) {
      return false;
    }

    if (type != null && type.isNotEmpty && kos.type.toLowerCase() != type) {
      return false;
    }

    final kosFacilities = kos.facilities
        .map((facility) => facility.toLowerCase())
        .toSet();
    return facilities.every(kosFacilities.contains);
  }).toList();
}

/// Kontrak akses detail satu kos aktif berdasarkan ID.
abstract class KosDetailRepository {
  Future<KosModel?> fetchKosDetail(String id);
}

/// Implementasi repository kos menggunakan Supabase PostgREST.
class SupabaseKosRepository
    implements
        KosRepository,
        KosSearchRepository,
        KosDetailRepository,
        OwnerKosRepository {
  SupabaseKosRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get _resolvedClient => _client ?? Supabase.instance.client;

  static const _photoBucket = 'kos-photos';
  static const _maxPhotoCount = 5;

  @override
  Future<List<KosModel>> fetchMyKos() async {
    final ownerId = await _requireOwnerId();
    final response = await _resolvedClient
        .from('kos')
        .select()
        .eq('owner_id', ownerId)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => KosModel.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  @override
  Future<KosModel> createKos(
    KosWriteData data, {
    List<XFile> photos = const [],
  }) async {
    _validateWrite(data, photos.length);
    final ownerId = await _requireOwnerId();
    final kosId = _newUuid();
    final uploaded = await _uploadPhotos(ownerId, kosId, photos);

    try {
      final response = await _resolvedClient
          .from('kos')
          .insert({
            ...data.toJson(),
            'id': kosId,
            'owner_id': ownerId,
            'photo_urls': uploaded.urls,
          })
          .select()
          .single();
      return KosModel.fromJson(Map<String, dynamic>.from(response));
    } on Exception {
      await _cleanupUploadedPhotos(uploaded.paths);
      rethrow;
    }
  }

  @override
  Future<KosModel> updateKos(
    String kosId,
    KosWriteData data, {
    required List<String> retainedPhotoUrls,
    List<XFile> newPhotos = const [],
  }) async {
    _validateWrite(data, retainedPhotoUrls.length + newPhotos.length);
    final ownerId = await _requireOwnerId();
    final currentResponse = await _resolvedClient
        .from('kos')
        .select('photo_urls')
        .eq('id', kosId)
        .eq('owner_id', ownerId)
        .isFilter('deleted_at', null)
        .maybeSingle();
    if (currentResponse == null) {
      throw const KosRepositoryException('Kos tidak ditemukan.');
    }

    final currentUrls = (currentResponse['photo_urls'] as List<dynamic>? ?? [])
        .map((url) => url.toString())
        .toList();
    if (retainedPhotoUrls.toSet().length != retainedPhotoUrls.length ||
        !currentUrls.toSet().containsAll(retainedPhotoUrls)) {
      throw const KosRepositoryException(
        'Daftar foto yang dipertahankan tidak valid.',
      );
    }

    final pathsToRemove = _photoPathsForKos(
      currentUrls.where((url) => !retainedPhotoUrls.contains(url)),
      ownerId,
      kosId,
    );
    final uploaded = await _uploadPhotos(ownerId, kosId, newPhotos);

    final Map<String, dynamic>? response;
    try {
      response = await _resolvedClient
          .from('kos')
          .update({
            ...data.toJson(),
            'photo_urls': [...retainedPhotoUrls, ...uploaded.urls],
          })
          .eq('id', kosId)
          .eq('owner_id', ownerId)
          .isFilter('deleted_at', null)
          .select()
          .maybeSingle();
    } on Exception {
      await _cleanupUploadedPhotos(uploaded.paths);
      rethrow;
    }
    if (response == null) {
      await _cleanupUploadedPhotos(uploaded.paths);
      throw const KosRepositoryException('Kos tidak ditemukan.');
    }

    if (pathsToRemove.isNotEmpty) {
      try {
        await _resolvedClient.storage.from(_photoBucket).remove(pathsToRemove);
      } on Exception {
        throw const KosRepositoryException(
          'Kos berhasil diperbarui, tetapi foto lama gagal dihapus. Muat ulang daftar kos.',
        );
      }
    }
    return KosModel.fromJson(Map<String, dynamic>.from(response));
  }

  @override
  Future<void> softDeleteKos(String kosId) async {
    final ownerId = await _requireOwnerId();
    final existing = await _resolvedClient
        .from('kos')
        .select('id')
        .eq('id', kosId)
        .eq('owner_id', ownerId)
        .isFilter('deleted_at', null)
        .maybeSingle();
    if (existing == null) {
      throw const KosRepositoryException('Kos tidak ditemukan.');
    }
    await _resolvedClient
        .from('kos')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', kosId)
        .eq('owner_id', ownerId)
        .isFilter('deleted_at', null);
  }

  Future<String> _requireOwnerId() async {
    final user = _resolvedClient.auth.currentUser;
    if (user == null) {
      throw const KosRepositoryException('Silakan masuk sebagai Owner.');
    }

    final profile = await _resolvedClient
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .maybeSingle();
    if (profile == null || profile['role'] != 'owner') {
      throw const KosRepositoryException('Akun ini bukan Owner.');
    }
    return user.id;
  }

  void _validateWrite(KosWriteData data, int photoCount) {
    final validationError = data.validationError;
    if (validationError != null) {
      throw KosRepositoryException(validationError);
    }
    if (photoCount > _maxPhotoCount) {
      throw const KosRepositoryException('Maksimal 5 foto untuk setiap kos.');
    }
  }

  Future<_UploadedKosPhotos> _uploadPhotos(
    String ownerId,
    String kosId,
    List<XFile> photos,
  ) async {
    final paths = <String>[];
    final urls = <String>[];
    final storage = _resolvedClient.storage.from(_photoBucket);

    try {
      for (final photo in photos) {
        final extension = _safeExtension(photo.name);
        final path = '$ownerId/$kosId/${_newUuid()}.$extension';
        await storage.uploadBinary(
          path,
          await photo.readAsBytes(),
          fileOptions: FileOptions(
            contentType: _contentTypeForExtension(extension),
            upsert: false,
          ),
        );
        paths.add(path);
        urls.add(storage.getPublicUrl(path));
      }
    } on Exception {
      await _cleanupUploadedPhotos(paths);
      rethrow;
    }

    return _UploadedKosPhotos(urls: urls, paths: paths);
  }

  Future<void> _cleanupUploadedPhotos(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _resolvedClient.storage.from(_photoBucket).remove(paths);
    } on Exception {
      throw const KosRepositoryException(
        'Foto sementara gagal dibersihkan setelah operasi kos gagal.',
      );
    }
  }

  List<String> _photoPathsForKos(
    Iterable<String> urls,
    String ownerId,
    String kosId,
  ) {
    final prefix = '$ownerId/$kosId/';
    return urls.map((url) {
      final segments = Uri.parse(url).pathSegments;
      final bucketIndex = segments.indexOf(_photoBucket);
      if (bucketIndex == -1 || bucketIndex + 1 >= segments.length) {
        throw const KosRepositoryException('URL foto kos tidak valid.');
      }
      final path = segments.sublist(bucketIndex + 1).join('/');
      if (!path.startsWith(prefix)) {
        throw const KosRepositoryException(
          'Foto tersebut bukan milik kos ini.',
        );
      }
      return path;
    }).toList();
  }

  String _safeExtension(String fileName) {
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'jpg';
    return RegExp(r'^[a-z0-9]{1,8}$').hasMatch(extension) ? extension : 'jpg';
  }

  String _contentTypeForExtension(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'heif':
        return 'image/heif';
      default:
        return 'image/jpeg';
    }
  }

  String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0'));
    final value = hex.join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  @override
  Future<List<KosModel>> fetchActiveKos() async {
    final response = await _resolvedClient
        .from('kos')
        .select()
        .isFilter('deleted_at', null)
        .inFilter('status', const ['tersedia', 'penuh'])
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => KosModel.fromJson(Map<String, dynamic>.from(row as Map)))
        .where((kos) => kos.isActiveForSeeker)
        .toList();
  }

  @override
  Future<List<KosModel>> searchActiveKos(KosSearchCriteria criteria) async {
    var request = _resolvedClient
        .from('kos')
        .select()
        .isFilter('deleted_at', null)
        .inFilter('status', const ['tersedia', 'penuh']);

    final query = criteria.query.trim();
    if (query.isNotEmpty) {
      final pattern = '"%${_escapeFilterValue(query)}%"';
      request = request.or(
        'city.ilike.$pattern,district.ilike.$pattern,address.ilike.$pattern',
      );
    }

    final area = criteria.area?.trim();
    if (area != null && area.isNotEmpty) {
      final value = '"${_escapeFilterValue(area)}"';
      request = request.or('city.ilike.$value,district.ilike.$value');
    }

    if (criteria.maxMonthlyPrice != null) {
      request = request.lte('monthly_price', criteria.maxMonthlyPrice!);
    }

    final type = criteria.type?.trim();
    if (type != null && type.isNotEmpty) {
      request = request.eq('type', type.toLowerCase());
    }

    final facilities = criteria.facilities
        .map((facility) => facility.trim())
        .where((facility) => facility.isNotEmpty)
        .toList();
    if (facilities.isNotEmpty) {
      request = request.contains('facilities', facilities);
    }

    final response = await request.order('created_at', ascending: false);
    return filterKosByCriteria(
      (response as List<dynamic>).map(
        (row) => KosModel.fromJson(Map<String, dynamic>.from(row as Map)),
      ),
      criteria,
    );
  }

  @override
  Future<KosModel?> fetchKosDetail(String id) async {
    final response = await _resolvedClient
        .from('kos')
        .select()
        .eq('id', id)
        .isFilter('deleted_at', null)
        .inFilter('status', const ['tersedia', 'penuh'])
        .maybeSingle();

    if (response == null) {
      return null;
    }
    final kos = KosModel.fromJson(Map<String, dynamic>.from(response));
    return kos.isActiveForSeeker ? kos : null;
  }

  String _escapeFilterValue(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}
