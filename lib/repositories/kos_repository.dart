import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos_model.dart';

/// Kontrak akses daftar kos aktif untuk mempermudah pengujian.
abstract class KosRepository {
  Future<List<KosModel>> fetchActiveKos();
}

/// Kontrak akses detail satu kos aktif berdasarkan ID.
abstract class KosDetailRepository {
  Future<KosModel?> fetchKosDetail(String id);
}

/// Implementasi repository kos menggunakan Supabase PostgREST.
class SupabaseKosRepository implements KosRepository, KosDetailRepository {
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
}
