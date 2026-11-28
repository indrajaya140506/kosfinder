import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos_model.dart';

/// Kontrak akses data kos untuk mempermudah pengujian tanpa koneksi langsung.
abstract class KosRepository {
  Future<List<KosModel>> fetchActiveKos();
}

/// Implementasi [KosRepository] menggunakan Supabase PostgREST.
class SupabaseKosRepository implements KosRepository {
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
}
