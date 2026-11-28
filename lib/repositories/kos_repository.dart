import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos_model.dart';

/// Kontrak akses daftar kos aktif untuk mempermudah pengujian.
abstract class KosRepository {
  Future<List<KosModel>> fetchActiveKos();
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
    implements KosRepository, KosSearchRepository, KosDetailRepository {
  SupabaseKosRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get _resolvedClient => _client ?? Supabase.instance.client;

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
