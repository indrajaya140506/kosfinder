import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  UserProfile? registrationProfile;
  UserProfile? loginProfile;
  UserRole? registeredRole;
  int registerCallCount = 0;
  int loginCallCount = 0;
  int resendCallCount = 0;
  String? resentEmail;

  @override
  Future<UserProfile?> loadCurrentProfile() async => null;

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
    return registrationProfile;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    loginCallCount++;
    return loginProfile ?? _profile(role: UserRole.seeker);
  }

  @override
  Future<void> resendSignupConfirmation({required String email}) async {
    resendCallCount++;
    resentEmail = email;
  }

  @override
  Future<void> logout() async {}
}

class _EmptyKosRepository implements KosRepository {
  @override
  Future<List<KosModel>> fetchActiveKos() async => const [];
}

UserProfile _profile({required UserRole role}) {
  return UserProfile(id: 'user-1', fullName: 'Komang', role: role);
}

Future<void> _openAuthScreen(
  WidgetTester tester,
  _FakeAuthRepository auth,
) async {
  await tester.pumpWidget(
    KosFinderApp(
      status: const AppStatus(supabaseConfigured: false),
      authRepository: auth,
      kosRepository: _EmptyKosRepository(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Masuk'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Owner login navigates to the Owner dashboard', (tester) async {
    final auth = _FakeAuthRepository()
      ..loginProfile = _profile(role: UserRole.owner);
    await _openAuthScreen(tester, auth);

    await tester.enterText(
      find.byKey(const ValueKey('auth-email-field')),
      'owner@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password-field')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Owner'), findsOneWidget);
    expect(find.text('Selamat datang, Komang'), findsOneWidget);
  });

  testWidgets('registration saves the selected Owner role and navigates', (
    tester,
  ) async {
    final auth = _FakeAuthRepository()
      ..registrationProfile = _profile(role: UserRole.owner);
    await _openAuthScreen(tester, auth);

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('auth-name-field')),
      'Komang',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-email-field')),
      'owner@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password-field')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('auth-role-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Owner').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();

    expect(auth.registerCallCount, 1);
    expect(auth.registeredRole, UserRole.owner);
    expect(find.text('Dashboard Owner'), findsOneWidget);
  });

  testWidgets('Seeker login returns to the public kos list', (tester) async {
    final auth = _FakeAuthRepository()
      ..loginProfile = _profile(role: UserRole.seeker);
    await _openAuthScreen(tester, auth);

    await tester.enterText(
      find.byKey(const ValueKey('auth-email-field')),
      'seeker@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password-field')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Akun KosFinder'), findsNothing);
  });

  testWidgets('login form shows validation feedback for empty fields', (
    tester,
  ) async {
    final auth = _FakeAuthRepository();
    await _openAuthScreen(tester, auth);

    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(auth.loginCallCount, 0);
  });

  testWidgets('login form can request a signup confirmation email', (
    tester,
  ) async {
    final auth = _FakeAuthRepository();
    await _openAuthScreen(tester, auth);

    await tester.enterText(
      find.byKey(const ValueKey('auth-email-field')),
      'owner@example.com',
    );
    await tester.tap(find.byKey(const ValueKey('auth-resend-verification')));
    await tester.pumpAndSettle();

    expect(auth.resendCallCount, 1);
    expect(auth.resentEmail, 'owner@example.com');
    expect(find.textContaining('tautan verifikasi'), findsOneWidget);
  });
}
