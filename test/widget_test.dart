import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/screens/about_screen.dart';

void main() {
  group('AppConfig', () {
    test('returns false when url or anonKey is empty or whitespace', () {
      expect(AppConfig.isSupabaseConfigured(url: '', anonKey: 'abc'), isFalse);
      expect(
        AppConfig.isSupabaseConfigured(
          url: 'https://example.supabase.co',
          anonKey: '   ',
        ),
        isFalse,
      );
    });

    test('returns false when url has no scheme or host', () {
      expect(
        AppConfig.isSupabaseConfigured(url: 'not-a-url', anonKey: 'anon-key'),
        isFalse,
      );
    });

    test('returns true when valid url and anonKey are provided', () {
      expect(
        AppConfig.isSupabaseConfigured(
          url: 'https://example.supabase.co',
          anonKey: 'public-anon-key',
        ),
        isTrue,
      );
    });
  });

  group('AppStatus', () {
    test('isReady is true only when configured without init error', () {
      const ready = AppStatus(supabaseConfigured: true);
      const unconfigured = AppStatus(supabaseConfigured: false);
      const errored = AppStatus(
        supabaseConfigured: true,
        initializationError: 'network error',
      );

      expect(ready.isReady, isTrue);
      expect(unconfigured.isReady, isFalse);
      expect(errored.isReady, isFalse);
    });
  });

  testWidgets('AboutScreen displays app info and creator identity', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

    expect(find.text('KosFinder'), findsOneWidget);
    expect(
      find.text('2455011001 - Komang Indrajaya Darmawiguna'),
      findsOneWidget,
    );
  });

  testWidgets('KosFinderApp navigates to AboutScreen from home', (
    tester,
  ) async {
    await tester.pumpWidget(const KosFinderApp());

    expect(find.text('KosFinder'), findsOneWidget);
    expect(
      find.text('Konfigurasi Supabase belum diisi melalui --dart-define.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Tentang Aplikasi'));
    await tester.pumpAndSettle();

    expect(
      find.text('2455011001 - Komang Indrajaya Darmawiguna'),
      findsOneWidget,
    );
  });
}
