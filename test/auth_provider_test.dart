import 'package:flutter_test/flutter_test.dart';

import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  UserProfile? sessionProfile;
  UserProfile? registrationResult;
  UserProfile? loginResult;
  Exception? sessionFailure;
  Exception? registrationFailure;
  Exception? loginFailure;
  Exception? logoutFailure;
  UserRole? registeredRole;
  int registerCallCount = 0;
  int loginCallCount = 0;
  int logoutCallCount = 0;

  @override
  Future<UserProfile?> loadCurrentProfile() async {
    if (sessionFailure != null) {
      throw sessionFailure!;
    }
    return sessionProfile;
  }

  @override
  Future<UserProfile?> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async {
    registerCallCount++;
    registeredRole = role;
    if (registrationFailure != null) {
      throw registrationFailure!;
    }
    return registrationResult;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    loginCallCount++;
    if (loginFailure != null) {
      throw loginFailure!;
    }
    return loginResult ?? _profile(role: UserRole.seeker);
  }

  @override
  Future<void> logout() async {
    logoutCallCount++;
    if (logoutFailure != null) {
      throw logoutFailure!;
    }
  }
}

UserProfile _profile({UserRole role = UserRole.seeker}) {
  return UserProfile(
    id: 'user-1',
    fullName: 'Komang',
    role: role,
    phone: '081234567890',
  );
}

void main() {
  group('UserProfile', () {
    test('parses the fixed role and profile fields from Supabase JSON', () {
      final profile = UserProfile.fromJson({
        'id': 'user-1',
        'full_name': 'Komang',
        'role': 'owner',
        'phone': '081234567890',
        'created_at': '2026-01-01T00:00:00Z',
      });

      expect(profile.id, 'user-1');
      expect(profile.fullName, 'Komang');
      expect(profile.role, UserRole.owner);
      expect(profile.phone, '081234567890');
      expect(profile.createdAt, DateTime.utc(2026));
    });

    test('rejects unknown roles instead of assigning a default role', () {
      expect(
        () => UserProfile.fromJson({
          'id': 'user-1',
          'full_name': 'Komang',
          'role': 'admin',
        }),
        throwsFormatException,
      );
    });
  });

  group('AuthProvider', () {
    test(
      'rejects empty registration and login fields before repository calls',
      () async {
        final repository = _FakeAuthRepository();
        final provider = AuthProvider(repository: repository);

        final missingEmail = await provider.login(
          email: ' ',
          password: 'password',
        );
        expect(missingEmail, isFalse);
        expect(provider.errorMessage, 'Email wajib diisi.');

        final missingPassword = await provider.login(
          email: 'user@example.com',
          password: '',
        );
        expect(missingPassword, isFalse);
        expect(provider.errorMessage, 'Password wajib diisi.');

        final missingName = await provider.register(
          email: 'user@example.com',
          password: 'password',
          fullName: ' ',
          role: UserRole.owner,
        );
        expect(missingName, isFalse);
        expect(provider.errorMessage, 'Nama lengkap wajib diisi.');

        final missingRegistrationEmail = await provider.register(
          email: '',
          password: 'password',
          fullName: 'Komang',
          role: UserRole.owner,
        );
        expect(missingRegistrationEmail, isFalse);
        expect(provider.errorMessage, 'Email wajib diisi.');

        final missingRegistrationPassword = await provider.register(
          email: 'user@example.com',
          password: '',
          fullName: 'Komang',
          role: UserRole.owner,
        );
        expect(missingRegistrationPassword, isFalse);
        expect(provider.errorMessage, 'Password wajib diisi.');

        expect(repository.loginCallCount, 0);
        expect(repository.registerCallCount, 0);
      },
    );

    test(
      'registers with the selected role and keeps it in the profile',
      () async {
        final repository = _FakeAuthRepository()
          ..registrationResult = _profile(role: UserRole.owner);
        final provider = AuthProvider(repository: repository);

        final result = await provider.register(
          email: 'owner@example.com',
          password: 'password',
          fullName: 'Komang',
          role: UserRole.owner,
        );

        expect(result, isTrue);
        expect(repository.registeredRole, UserRole.owner);
        expect(provider.profile?.role, UserRole.owner);
        expect(provider.isOwner, isTrue);
        expect(provider.errorMessage, isNull);
      },
    );

    test('restores the saved profile and clears it after logout', () async {
      final repository = _FakeAuthRepository()
        ..sessionProfile = _profile(role: UserRole.owner);
      final provider = AuthProvider(repository: repository);

      await provider.loadSession();

      expect(provider.isAuthenticated, isTrue);
      expect(provider.profile?.role, UserRole.owner);

      final logoutResult = await provider.logout();

      expect(logoutResult, isTrue);
      expect(provider.profile, isNull);
      expect(provider.isAuthenticated, isFalse);
      expect(repository.logoutCallCount, 1);
    });

    test(
      'reports connection failures without creating an authenticated state',
      () async {
        final repository = _FakeAuthRepository()
          ..loginFailure = Exception('offline');
        final provider = AuthProvider(repository: repository);

        final result = await provider.login(
          email: 'user@example.com',
          password: 'password',
        );

        expect(result, isFalse);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.errorMessage, contains('Gagal login'));
        expect(provider.isLoading, isFalse);
      },
    );

    test(
      'reports when email confirmation is required after registration',
      () async {
        final provider = AuthProvider(repository: _FakeAuthRepository());

        final result = await provider.register(
          email: 'user@example.com',
          password: 'password',
          fullName: 'Komang',
          role: UserRole.seeker,
        );

        expect(result, isTrue);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.noticeMessage, contains('Verifikasi email'));
      },
    );
  });
}
