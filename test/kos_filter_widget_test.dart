import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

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
  required String city,
  required String district,
  required String type,
  required int price,
  required List<String> facilities,
}) {
  return KosModel(
    id: id,
    ownerId: 'owner-$id',
    name: name,
    type: type,
    monthlyPrice: price,
    city: city,
    district: district,
    address: 'Jl. Mawar No. 1',
    description: 'Kos nyaman',
    facilities: facilities,
    contactPhone: '081234567890',
    availableRooms: 2,
    status: 'tersedia',
    photoUrls: const [],
  );
}

List<KosModel> _kosSamples() => [
  _sampleKos(
    id: 'renon',
    name: 'Kos Renon',
    city: 'Denpasar',
    district: 'Renon',
    type: 'putri',
    price: 1500000,
    facilities: const ['WiFi', 'AC'],
  ),
  _sampleKos(
    id: 'sanur',
    name: 'Kos Sanur',
    city: 'Denpasar',
    district: 'Sanur',
    type: 'putra',
    price: 900000,
    facilities: const ['WiFi'],
  ),
];

Widget _app(_FakeKosRepository repository) {
  return KosFinderApp(
    status: const AppStatus(supabaseConfigured: true),
    kosRepository: repository,
  );
}

void main() {
  testWidgets('search field filters by location text', (tester) async {
    final repository = _FakeKosRepository(handler: () async => _kosSamples());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Kos Renon'), findsOneWidget);
    expect(find.text('Kos Sanur'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('kos-search-field')),
      'Renon',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Kos Renon'), findsOneWidget);
    expect(find.text('Kos Sanur'), findsNothing);
  });

  testWidgets('filter bottom sheet combines all selected criteria', (
    tester,
  ) async {
    final repository = _FakeKosRepository(handler: () async => _kosSamples());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter kos'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('filter-area-field')),
      'Renon',
    );
    await tester.enterText(
      find.byKey(const ValueKey('filter-price-field')),
      '1600000',
    );
    await tester.tap(find.byKey(const ValueKey('filter-type-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Putri').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('filter-facilities-field')),
      'WiFi, AC',
    );
    await tester.tap(find.text('Terapkan Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Renon'), findsOneWidget);
    expect(find.text('Kos Sanur'), findsNothing);
  });

  testWidgets('shows no-results message and clears search criteria', (
    tester,
  ) async {
    final repository = _FakeKosRepository(handler: () async => _kosSamples());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('kos-search-field')),
      'Tidak ada',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Kos tidak ditemukan'), findsOneWidget);

    await tester.tap(find.text('Hapus Pencarian/Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Renon'), findsOneWidget);
    expect(find.text('Kos Sanur'), findsOneWidget);
  });

  testWidgets('shows retry after search error and retries the same query', (
    tester,
  ) async {
    var shouldFail = false;
    final repository = _FakeKosRepository(
      handler: () async {
        if (shouldFail) {
          throw Exception('Network error');
        }
        return _kosSamples();
      },
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    shouldFail = true;
    await tester.enterText(
      find.byKey(const ValueKey('kos-search-field')),
      'Renon',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat daftar kos'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Renon'), findsOneWidget);
    expect(find.text('Kos Sanur'), findsNothing);
  });
}
