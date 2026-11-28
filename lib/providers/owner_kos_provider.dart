import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos_model.dart';
import '../repositories/kos_repository.dart';

class OwnerKosProvider extends ChangeNotifier {
  OwnerKosProvider({required OwnerKosRepository repository})
    : _repository = repository;

  static const maxPhotoCount = 5;

  final OwnerKosRepository _repository;

  List<KosModel> _items = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<KosModel> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadMyKos() async {
    if (!_beginOperation()) return;

    try {
      _items = await _repository.fetchMyKos();
    } on Exception catch (error) {
      _errorMessage = _friendlyError(
        error,
        'Gagal memuat daftar kos milik Anda. Periksa koneksi lalu coba lagi.',
      );
    } finally {
      _finishOperation();
    }
  }

  Future<bool> createKos(
    KosWriteData data, {
    List<XFile> photos = const [],
  }) async {
    final validationError = _validationError(data, photos.length);
    if (validationError != null) {
      _setValidationError(validationError);
      return false;
    }
    if (!_beginOperation()) return false;

    try {
      final kos = await _repository.createKos(data, photos: photos);
      _items = [kos, ..._items.where((item) => item.id != kos.id)];
      return true;
    } on Exception catch (error) {
      _errorMessage = _friendlyError(
        error,
        'Gagal menambahkan kos. Periksa koneksi lalu coba lagi.',
      );
      return false;
    } finally {
      _finishOperation();
    }
  }

  Future<bool> updateKos(
    String kosId,
    KosWriteData data, {
    required List<String> retainedPhotoUrls,
    List<XFile> newPhotos = const [],
  }) async {
    final validationError = _validationError(
      data,
      retainedPhotoUrls.length + newPhotos.length,
    );
    if (validationError != null) {
      _setValidationError(validationError);
      return false;
    }
    if (!_beginOperation()) return false;

    try {
      final kos = await _repository.updateKos(
        kosId,
        data,
        retainedPhotoUrls: retainedPhotoUrls,
        newPhotos: newPhotos,
      );
      _items = [
        for (final item in _items)
          if (item.id == kos.id) kos else item,
      ];
      return true;
    } on Exception catch (error) {
      _errorMessage = _friendlyError(
        error,
        'Gagal memperbarui kos. Periksa koneksi lalu coba lagi.',
      );
      return false;
    } finally {
      _finishOperation();
    }
  }

  Future<bool> updateAvailableRooms(String kosId, int availableRooms) async {
    if (availableRooms < 0) {
      _setValidationError('Jumlah kamar tersedia tidak boleh negatif.');
      return false;
    }

    KosModel? currentKos;
    for (final item in _items) {
      if (item.id == kosId) {
        currentKos = item;
        break;
      }
    }
    if (currentKos == null) {
      _setValidationError('Kos tidak ditemukan. Muat ulang daftar kos.');
      return false;
    }

    final status = currentKos.status == 'nonaktif'
        ? 'nonaktif'
        : availableRooms == 0
        ? 'penuh'
        : 'tersedia';
    return updateKos(
      kosId,
      KosWriteData(
        name: currentKos.name,
        type: currentKos.type,
        monthlyPrice: currentKos.monthlyPrice,
        city: currentKos.city,
        district: currentKos.district,
        address: currentKos.address,
        description: currentKos.description,
        facilities: currentKos.facilities,
        contactPhone: currentKos.contactPhone,
        availableRooms: availableRooms,
        status: status,
      ),
      retainedPhotoUrls: currentKos.photoUrls,
    );
  }

  Future<bool> softDeleteKos(String kosId) async {
    if (!_beginOperation()) return false;

    try {
      await _repository.softDeleteKos(kosId);
      _items = _items.where((item) => item.id != kosId).toList();
      return true;
    } on Exception catch (error) {
      _errorMessage = _friendlyError(
        error,
        'Gagal menghapus kos. Periksa koneksi lalu coba lagi.',
      );
      return false;
    } finally {
      _finishOperation();
    }
  }

  String? _validationError(KosWriteData data, int photoCount) {
    final dataError = data.validationError;
    if (dataError != null) return dataError;
    if (photoCount > maxPhotoCount) {
      return 'Maksimal 5 foto untuk setiap kos.';
    }
    return null;
  }

  bool _beginOperation() {
    if (_isLoading) {
      _setValidationError('Tunggu proses sebelumnya selesai.');
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  void _finishOperation() {
    _isLoading = false;
    notifyListeners();
  }

  void _setValidationError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  String _friendlyError(Exception error, String fallback) {
    if (error is KosRepositoryException) return error.message;
    if (error is PostgrestException && error.code == '42501') {
      return 'Akses ditolak oleh kebijakan keamanan (RLS). Pastikan akun Owner memiliki izin.';
    }
    if (error is StorageException &&
        (error.statusCode == '401' || error.statusCode == '403')) {
      return 'Akses foto ditolak oleh kebijakan keamanan Storage.';
    }
    return fallback;
  }
}
