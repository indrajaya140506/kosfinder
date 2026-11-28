import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';

class _FakeDetailRepository implements KosRepository, KosDetailRepository {
  _FakeDetailRepository({
    required this.listHandler,
    required this.detailHandler,
  });

  final Future<List<KosModel>> Function() listHandler;
  final Future<KosModel?> Function(String id) detailHandler;
  int detailCallCount = 0;

  @override
  Future<List<KosModel>> fetchActiveKos() => listHandler();

  @override
  Future<KosModel?> fetchKosDetail(String id) {
    detailCallCount++;
    return detailHandler(id);
  }
}

KosModel _detailSample({
  String id = 'kos-1',
  String status = 'tersedia',
  List<String> photoUrls = const [],
  String contactPhone = '081234567890',
}) {
  return KosModel(
    id: id,
    ownerId: 'owner-1',
    name: 'Kos Harmoni',
    type: 'campur',
    monthlyPrice: 1750000,
    city: 'Denpasar',
    district: 'Denpasar Barat',
    address: 'Jl. Teuku Umar No. 25',
    description: 'Kos strategis dekat pusat kota dan kampus.',
    facilities: const ['WiFi', 'AC', 'Parkir Motor'],
    contactPhone: contactPhone,
    availableRooms: status == 'penuh' ? 0 : 4,
    status: status,
    photoUrls: photoUrls,
  );
}

void main() {
  group('WhatsApp and Tel URI helpers', () {
    test('normalizes Indonesian 08xx phone to 628xx wa.me URI', () {
      final uri = buildWhatsAppUri('0812-3456-7890', kosName: 'Kos Harmoni');
      expect(uri, isNotNull);
      expect(uri!.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], contains('Kos Harmoni'));
    });

    test('returns null when phone has no digits', () {
      expect(buildWhatsAppUri('---'), isNull);
      expect(buildTelUri('---'), isNull);
    });
  });

  group('KosListProvider.loadKosDetail', () {
    test('US03-AC1 loads active kos detail', () async {
      final repo = _FakeDetailRepository(
        listHandler: () async => const [],
        detailHandler: (_) async => _detailSample(),
      );
      final provider = KosListProvider(repository: repo);

      await provider.loadKosDetail('kos-1');

      expect(provider.isDetailLoading, isFalse);
      expect(provider.isDetailUnavailable, isFalse);
      expect(provider.detailErrorMessage, isNull);
      expect(provider.selectedKos?.name, 'Kos Harmoni');
    });

    test('US03-AC2 marks unavailable when kos is null/nonaktif', () async {
      final repo = _FakeDetailRepository(
        listHandler: () async => const [],
        detailHandler: (_) async => null,
      );
      final provider = KosListProvider(repository: repo);

      await provider.loadKosDetail('kos-nonaktif');

      expect(provider.isDetailUnavailable, isTrue);
      expect(provider.selectedKos, isNull);
      expect(provider.detailErrorMessage, isNull);
    });

    test('US03-AC2 sets error message when connection fails', () async {
      final repo = _FakeDetailRepository(
        listHandler: () async => const [],
        detailHandler: (_) async => throw Exception('Network timeout'),
      );
      final provider = KosListProvider(repository: repo);

      await provider.loadKosDetail('kos-1');

      expect(provider.detailErrorMessage, isNotNull);
      expect(provider.isDetailUnavailable, isFalse);
      expect(provider.selectedKos, isNull);
    });
  });

  group('KosDetailScreen', () {
    testWidgets(
      'US03-AC1 displays mandatory attributes, caps 5 photos, and launches WhatsApp',
      (tester) async {
        final sixPhotos = List.generate(
          6,
          (i) => 'https://example.com/photo_${i + 1}.jpg',
        );
        final repo = _FakeDetailRepository(
          listHandler: () async => [_detailSample(photoUrls: sixPhotos)],
          detailHandler: (_) async => _detailSample(photoUrls: sixPhotos),
        );
        Uri? launchedUri;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppStatus>.value(
                value: const AppStatus(supabaseConfigured: true),
              ),
              ChangeNotifierProvider(
                create: (_) => KosListProvider(repository: repo),
              ),
            ],
            child: MaterialApp(
              home: KosDetailScreen(
                kosId: 'kos-1',
                launchUrlFn: (uri) async {
                  launchedUri = uri;
                  return true;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Harmoni'), findsOneWidget);
        expect(find.text('Tersedia'), findsOneWidget);
        expect(find.text('Rp 1.750.000/bln'), findsOneWidget);
        expect(find.text('Kos Campur • Sisa kamar: 4'), findsOneWidget);
        expect(
          find.text('Jl. Teuku Umar No. 25, Denpasar Barat, Denpasar'),
          findsOneWidget,
        );
        expect(
          find.text('Kos strategis dekat pusat kota dan kampus.'),
          findsOneWidget,
        );
        expect(find.text('WiFi'), findsOneWidget);
        expect(find.text('081234567890'), findsOneWidget);
        expect(find.text('1 / 5'), findsOneWidget);

        await tester.ensureVisible(find.text('Hubungi WhatsApp'));
        await tester.tap(find.text('Hubungi WhatsApp'));
        await tester.pump();

        expect(launchedUri, isNotNull);
        expect(launchedUri!.host, 'wa.me');
        expect(launchedUri!.path, '/6281234567890');
      },
    );

    testWidgets('US03-AC2 shows unavailable state when kos is inactive', (
      tester,
    ) async {
      final repo = _FakeDetailRepository(
        listHandler: () async => const [],
        detailHandler: (_) async => null,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => KosListProvider(repository: repo),
          child: const MaterialApp(home: KosDetailScreen(kosId: 'kos-1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Kos tidak tersedia atau sudah dinonaktifkan oleh pemilik.'),
        findsOneWidget,
      );
      expect(find.text('Kembali'), findsOneWidget);
    });

    testWidgets('US03-AC2 shows error and retries on connection failure', (
      tester,
    ) async {
      var fail = true;
      final repo = _FakeDetailRepository(
        listHandler: () async => const [],
        detailHandler: (_) async {
          if (fail) {
            throw Exception('Offline');
          }
          return _detailSample();
        },
      );

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => KosListProvider(repository: repo),
          child: const MaterialApp(home: KosDetailScreen(kosId: 'kos-1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Harmoni'), findsOneWidget);
      expect(repo.detailCallCount, 2);
    });

    testWidgets('US03-AC1 navigates from KosListScreen card to KosDetailScreen', (
      tester,
    ) async {
      final repo = _FakeDetailRepository(
        listHandler: () async => [_detailSample()],
        detailHandler: (_) async => _detailSample(),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppStatus>.value(
              value: const AppStatus(supabaseConfigured: true),
            ),
            ChangeNotifierProvider(
              create: (_) => KosListProvider(repository: repo),
            ),
          ],
          child: const MaterialApp(home: KosListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kos Harmoni'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Kos'), findsOneWidget);
      expect(find.text('Hubungi WhatsApp'), findsOneWidget);
    });
  });
}
