import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

abstract class AuthRepository {
  Future<UserProfile?> loadCurrentProfile();

  Future<UserProfile?> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  });

  Future<UserProfile> login({required String email, required String password});

  Future<void> resendSignupConfirmation({required String email});

  Future<void> logout();
}

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get _resolvedClient => _client ?? Supabase.instance.client;

  @override
  Future<UserProfile?> loadCurrentProfile() async {
    final session = _resolvedClient.auth.currentSession;
    if (session == null) {
      return null;
    }
    return _loadProfile(session.user.id);
  }

  @override
  Future<UserProfile?> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async {
    final metadata = <String, dynamic>{
      'full_name': fullName.trim(),
      'role': role.value,
    };
    final trimmedPhone = phone?.trim();
    if (trimmedPhone != null && trimmedPhone.isNotEmpty) {
      metadata['phone'] = trimmedPhone;
    }

    final response = await _resolvedClient.auth.signUp(
      email: email.trim(),
      password: password,
      data: metadata,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthRepositoryException(
        'Supabase tidak mengembalikan akun setelah registrasi.',
      );
    }
    if (response.session == null) {
      return null;
    }

    final profile = await _loadProfile(user.id);
    if (profile.role != role) {
      throw const AuthRepositoryException(
        'Peran profil tidak sesuai dengan peran saat registrasi.',
      );
    }
    return profile;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final response = await _resolvedClient.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthRepositoryException(
        'Supabase tidak mengembalikan akun setelah login.',
      );
    }
    return _loadProfile(user.id);
  }

  @override
  Future<void> resendSignupConfirmation({required String email}) async {
    await _resolvedClient.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  @override
  Future<void> logout() async {
    await _resolvedClient.auth.signOut();
  }

  Future<UserProfile> _loadProfile(String userId) async {
    final response = await _resolvedClient
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (response == null) {
      throw const AuthRepositoryException(
        'Profil pengguna tidak ditemukan setelah autentikasi.',
      );
    }
    return UserProfile.fromJson(Map<String, dynamic>.from(response));
  }
}
