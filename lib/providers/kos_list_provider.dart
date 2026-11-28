import 'package:flutter/foundation.dart';

import '../models/kos_model.dart';
import '../repositories/kos_repository.dart';

/// State management daftar kos aktif dan detail kos untuk Seeker.
class KosListProvider extends ChangeNotifier {
  KosListProvider({
    required KosRepository repository,
    KosDetailRepository? detailRepository,
    KosSearchRepository? searchRepository,
  }) : _repository = repository,
       _detailRepository =
           detailRepository ??
           (repository is KosDetailRepository
               ? repository as KosDetailRepository
               : null),
       _searchRepository =
           searchRepository ??
           (repository is KosSearchRepository
               ? repository as KosSearchRepository
               : null);

  final KosRepository _repository;
  final KosDetailRepository? _detailRepository;
  final KosSearchRepository? _searchRepository;

  List<KosModel> _items = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  String _searchQuery = '';
  String? _selectedArea;
  int? _maxMonthlyPrice;
  String? _selectedType;
  Set<String> _selectedFacilities = const {};
  int _loadRequestId = 0;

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
  String get searchQuery => _searchQuery;
  String? get selectedArea => _selectedArea;
  int? get maxMonthlyPrice => _maxMonthlyPrice;
  String? get selectedType => _selectedType;
  Set<String> get selectedFacilities => Set.unmodifiable(_selectedFacilities);

  KosModel? get selectedKos => _selectedKos;
  bool get isDetailLoading => _isDetailLoading;
  String? get detailErrorMessage => _detailErrorMessage;
  bool get isDetailUnavailable => _isDetailUnavailable;

  /// Memuat daftar kos aktif (`tersedia` dan `penuh`), menyembunyikan `nonaktif`.
  Future<void> loadKos() async {
    await _fetchKos();
  }

  /// Menerapkan kriteria pencarian dan memuat kos aktif yang cocok.
  Future<void> searchKos({
    String query = '',
    String? area,
    int? maxMonthlyPrice,
    String? type,
    Iterable<String> facilities = const [],
  }) async {
    _searchQuery = query.trim();
    final trimmedArea = area?.trim();
    _selectedArea = trimmedArea == null || trimmedArea.isEmpty
        ? null
        : trimmedArea;
    _maxMonthlyPrice = maxMonthlyPrice;
    final trimmedType = type?.trim();
    _selectedType = trimmedType == null || trimmedType.isEmpty
        ? null
        : trimmedType.toLowerCase();
    _selectedFacilities = facilities
        .map((facility) => facility.trim())
        .where((facility) => facility.isNotEmpty)
        .toSet();
    await _fetchKos(clearItems: true);
  }

  Future<void> _fetchKos({bool clearItems = false}) async {
    final requestId = ++_loadRequestId;
    if (clearItems) {
      _items = const [];
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final criteria = KosSearchCriteria(
        query: _searchQuery,
        area: _selectedArea,
        maxMonthlyPrice: _maxMonthlyPrice,
        type: _selectedType,
        facilities: _selectedFacilities,
      );
      final result = _searchRepository == null
          ? await _repository.fetchActiveKos()
          : await _searchRepository.searchActiveKos(criteria);
      if (requestId == _loadRequestId) {
        _items = filterKosByCriteria(result, criteria);
      }
    } catch (_) {
      if (requestId == _loadRequestId) {
        _errorMessage =
            'Gagal memuat daftar kos. Periksa koneksi internet Anda lalu coba lagi.';
      }
    } finally {
      if (requestId == _loadRequestId) {
        _isLoading = false;
        _hasLoaded = true;
        notifyListeners();
      }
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
