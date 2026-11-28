import 'package:flutter/foundation.dart';

import '../models/kos_model.dart';
import '../repositories/kos_repository.dart';

/// State management daftar kos aktif untuk Seeker.
class KosListProvider extends ChangeNotifier {
  KosListProvider({required KosRepository repository})
    : _repository = repository;

  final KosRepository _repository;

  List<KosModel> _items = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<KosModel> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Memuat daftar kos aktif (`tersedia` dan `penuh`), menyembunyikan `nonaktif`.
  Future<void> loadKos() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchActiveKos();
      _items = result.where((kos) => kos.isActiveForSeeker).toList();
    } catch (_) {
      _errorMessage =
          'Gagal memuat daftar kos. Periksa koneksi internet Anda lalu coba lagi.';
    } finally {
      _isLoading = false;
      _hasLoaded = true;
      notifyListeners();
    }
  }
}
