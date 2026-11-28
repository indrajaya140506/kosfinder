import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthRepository repository}) : _repository = repository;

  final AuthRepository _repository;

  UserProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;
  String? _noticeMessage;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _profile != null;
  bool get isOwner => _profile?.role == UserRole.owner;
  String? get errorMessage => _errorMessage;
  String? get noticeMessage => _noticeMessage;

  Future<void> loadSession() async {
    if (!_beginOperation()) {
      return;
    }

    try {
      _profile = await _repository.loadCurrentProfile();
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
    } on Exception {
      _errorMessage = 'Gagal memuat sesi pengguna. Silakan coba lagi.';
    } finally {
      _finishOperation();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async {
    final validationError = _registrationValidationError(
      email: email,
      password: password,
      fullName: fullName,
    );
    if (validationError != null) {
      _setValidationError(validationError);
      return false;
    }
    if (!_beginOperation()) {
      return false;
    }

    try {
      _profile = await _repository.register(
        email: email.trim(),
        password: password,
        fullName: fullName.trim(),
        role: role,
        phone: phone?.trim(),
      );
      if (_profile == null) {
        _noticeMessage =
            'Registrasi berhasil. Verifikasi email Anda sebelum login.';
      }
      return true;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Exception {
      _errorMessage =
          'Gagal mendaftar. Periksa koneksi internet lalu coba lagi.';
      return false;
    } finally {
      _finishOperation();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    final validationError = _credentialsValidationError(
      email: email,
      password: password,
    );
    if (validationError != null) {
      _setValidationError(validationError);
      return false;
    }
    if (!_beginOperation()) {
      return false;
    }

    try {
      _profile = await _repository.login(
        email: email.trim(),
        password: password,
      );
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.code == 'email_not_confirmed'
          ? 'Email belum diverifikasi. Periksa inbox atau kirim ulang email verifikasi.'
          : 'Gagal login: ${error.message}';
      return false;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Exception {
      _errorMessage = 'Gagal login. Periksa koneksi internet lalu coba lagi.';
      return false;
    } finally {
      _finishOperation();
    }
  }

  Future<bool> resendSignupConfirmation({required String email}) async {
    if (email.trim().isEmpty) {
      _setValidationError('Email wajib diisi.');
      return false;
    }
    if (!_beginOperation()) {
      return false;
    }

    try {
      await _repository.resendSignupConfirmation(email: email.trim());
      _noticeMessage =
          'Jika email terdaftar dan belum terverifikasi, tautan verifikasi akan dikirim. Periksa inbox dan spam.';
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.code == 'over_email_send_rate_limit'
          ? 'Email verifikasi baru saja diminta. Tunggu sebentar sebelum mencoba lagi.'
          : 'Gagal mengirim email verifikasi: ${error.message}';
      return false;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Exception {
      _errorMessage =
          'Gagal mengirim email verifikasi. Periksa koneksi lalu coba lagi.';
      return false;
    } finally {
      _finishOperation();
    }
  }

  Future<bool> logout() async {
    if (!_beginOperation()) {
      return false;
    }

    try {
      await _repository.logout();
      _profile = null;
      return true;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Exception {
      _errorMessage = 'Gagal logout. Silakan coba lagi.';
      return false;
    } finally {
      _finishOperation();
    }
  }

  bool _beginOperation() {
    if (_isLoading) {
      _setValidationError('Tunggu proses sebelumnya selesai.');
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
    return true;
  }

  void _finishOperation() {
    _isLoading = false;
    notifyListeners();
  }

  void _setValidationError(String message) {
    _errorMessage = message;
    _noticeMessage = null;
    notifyListeners();
  }

  String? _registrationValidationError({
    required String email,
    required String password,
    required String fullName,
  }) {
    if (fullName.trim().isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    return _credentialsValidationError(email: email, password: password);
  }

  String? _credentialsValidationError({
    required String email,
    required String password,
  }) {
    if (email.trim().isEmpty) {
      return 'Email wajib diisi.';
    }
    if (password.isEmpty) {
      return 'Password wajib diisi.';
    }
    return null;
  }
}
