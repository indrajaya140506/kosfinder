import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';

class _FakeKosRepository implements KosRepository {
  _FakeKosRepository({required this.handler});

  final Future<List<KosModel>> Function() handler;
  int callCount = 0;

  @override
  Future<List<KosModel>> fetchActiveKos() {
    callCount++;
    return handler();
  }
}

KosModel _sampleKos({
  required String id,
  required String name,
  String status = 'tersedia',
  int price = 1250000,
  DateTime? deletedAt,
}) {
  return KosModel(
    id: id,
    ownerId: 'owner-1',
    name: name,
    type: 'putra',
    monthlyPrice: price,
    city: 'Denpasar',
    district: 'Denpasar Selatan',
    address: 'Jl. Tukad Yeh Aya No. 10',
    description: 'Kos nyaman dekat kampus',
    facilities: const ['WiFi', 'AC'],
    contactPhone: '081234567890',
    availableRooms: status == 'penuh' ? 0 : 3,
    status: status,
    photoUrls: const [],
    deletedAt: deletedAt,
  );
}

void main() {
  group('KosModel', () {
    test('parses Supabase row json and formats labels correctly', () {
      final model = KosModel.fromJson({
        'id': 'kos-1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati',
        'type': 'putri',
        'monthly_price': 1500000,
        'city': 'Denpasar',
        'district': 'Renon',
        'address': 'Jl. Puputan No. 5',
        'description': 'Bersih dan tenang',
        'facilities': ['WiFi', 'Kamar Mandi Dalam'],
        'contact_phone': '081122334455',
        'available_rooms': 2,
        'status': 'tersedia',
        'photo_urls': ['https://example.com/1.jpg'],
        'deleted_at': null,
      });

      expect(model.id, 'kos-1');
      expect(model.monthlyPrice, 1500000);
      expect(model.formattedMonthlyPrice, 'Rp 1.500.000/bln');
      expect(model.typeLabel, 'Putri');
      expect(model.statusLabel, 'Tersedia');
      expect(model.isActiveForSeeker, isTrue);
      expect(model.facilities, ['WiFi', 'Kamar Mandi Dalam']);
      expect(model.photoUrls, ['https://example.com/1.jpg']);
    });

    test('treats nonaktif or soft-deleted kos as inactive for Seeker', () {
      final nonaktif = _sampleKos(id: '1', name: 'A', status: 'nonaktif');
      final deleted = _sampleKos(
        id: '2',
        name: 'B',
        status: 'tersedia',
        deletedAt: DateTime(2026, 1, 1),
      );
      final penuh = _sampleKos(id: '3', name: 'C', status: 'penuh');

      expect(nonaktif.isActiveForSeeker, isFalse);
      expect(deleted.isActiveForSeeker, isFalse);
      expect(penuh.isActiveForSeeker, isTrue);
      expect(penuh.isFull, isTrue);
      expect(penuh.statusLabel, 'Penuh');
    });
  });

  group('KosListProvider', () {
    test(
      'US01-AC1 loads active & full kos while hiding nonaktif and deleted',
      () async {
        final repo = _FakeKosRepository(
          handler: () async => [
            _sampleKos(id: '1', name: 'Kos Tersedia', status: 'tersedia'),
            _sampleKos(id: '2', name: 'Kos Penuh', status: 'penuh'),
            _sampleKos(id: '3', name: 'Kos Nonaktif', status: 'nonaktif'),
            _sampleKos(
              id: '4',
              name: 'Kos Arsip',
              status: 'tersedia',
              deletedAt: DateTime(2026, 1, 1),
            ),
          ],
        );
        final provider = KosListProvider(repository: repo);

        await provider.loadKos();

        expect(provider.isLoading, isFalse);
        expect(provider.hasLoaded, isTrue);
        expect(provider.errorMessage, isNull);
        expect(provider.items.map((e) => e.id).toList(), ['1', '2']);
      },
    );

    test('US01-AC2 marks empty state when no active kos exists', () async {
      final repo = _FakeKosRepository(handler: () async => const []);
      final provider = KosListProvider(repository: repo);

      await provider.loadKos();

      expect(provider.isEmpty, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.items, isEmpty);
    });

    test('US01-AC2 captures error message when connection fails', () async {
      final repo = _FakeKosRepository(
        handler: () async => throw Exception('SocketException'),
      );
      final provider = KosListProvider(repository: repo);

      await provider.loadKos();

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.errorMessage, isNotNull);
      expect(provider.items, isEmpty);
    });
  });

  group('KosListScreen', () {
    testWidgets('US01-AC1 shows tersedia and penuh cards without login', (
      tester,
    ) async {
      final repo = _FakeKosRepository(
        handler: () async => [
          _sampleKos(id: '1', name: 'Kos Anggrek', status: 'tersedia'),
          _sampleKos(id: '2', name: 'Kos Mawar', status: 'penuh'),
        ],
      );

      await tester.pumpWidget(
        KosFinderApp(
          status: const AppStatus(supabaseConfigured: true),
          kosRepository: repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kos Anggrek'), findsOneWidget);
      expect(find.text('Tersedia'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsOneWidget);
      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('Rp 1.250.000/bln'), findsNWidgets(2));
    });

    testWidgets('US01-AC2 displays empty state when list is empty', (
      tester,
    ) async {
      final repo = _FakeKosRepository(handler: () async => const []);

      await tester.pumpWidget(
        KosFinderApp(
          status: const AppStatus(supabaseConfigured: true),
          kosRepository: repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada kos aktif yang tersedia saat ini.'),
        findsOneWidget,
      );
      expect(find.text('Muat Ulang'), findsOneWidget);
    });

    testWidgets('US01-AC2 displays error state and retries on tap', (
      tester,
    ) async {
      var shouldFail = true;
      final repo = _FakeKosRepository(
        handler: () async {
          if (shouldFail) {
            throw Exception('Network error');
          }
          return [_sampleKos(id: '1', name: 'Kos Pulih')];
        },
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

      expect(find.text('Coba Lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Pulih'), findsOneWidget);
      expect(repo.callCount, 2);
    });
  });
}
