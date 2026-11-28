import 'package:flutter/foundation.dart';

import '../models/kos_model.dart';
import '../repositories/kos_repository.dart';

/// State management daftar kos aktif dan detail kos untuk Seeker.
class KosListProvider extends ChangeNotifier {
  KosListProvider({
    required KosRepository repository,
    KosDetailRepository? detailRepository,
  }) : _repository = repository,
       _detailRepository =
           detailRepository ??
           (repository is KosDetailRepository
               ? repository as KosDetailRepository
               : null);

  final KosRepository _repository;
  final KosDetailRepository? _detailRepository;

  List<KosModel> _items = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  KosModel? _selectedKos;
  bool _isDetailLoading = false;
  String? _detailErrorMessage;
  bool _isDetailUnavailable = false;

  List<KosModel> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  KosModel? get selectedKos => _selectedKos;
  bool get isDetailLoading => _isDetailLoading;
  String? get detailErrorMessage => _detailErrorMessage;
  bool get isDetailUnavailable => _isDetailUnavailable;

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

  /// Memuat detail kos aktif berdasarkan [kosId] dan menangani status nonaktif/error.
  Future<void> loadKosDetail(String kosId) async {
    if (_isDetailLoading) {
      return;
    }

    _isDetailLoading = true;
    _detailErrorMessage = null;
    _isDetailUnavailable = false;
    _selectedKos = null;
    notifyListeners();

    try {
      KosModel? detail;
      if (_detailRepository != null) {
        detail = await _detailRepository.fetchKosDetail(kosId);
      } else {
        final activeList = await _repository.fetchActiveKos();
        for (final item in activeList) {
          if (item.id == kosId) {
            detail = item;
            break;
          }
        }
      }

      if (detail == null || !detail.isActiveForSeeker) {
        _isDetailUnavailable = true;
      } else {
        _selectedKos = detail;
      }
    } catch (_) {
      _detailErrorMessage =
          'Gagal memuat detail kos. Periksa koneksi internet Anda lalu coba lagi.';
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }
}
