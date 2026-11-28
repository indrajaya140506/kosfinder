import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeKosRepository implements KosRepository {
  _FakeKosRepository({required this.handler});

  final Future<List<KosModel>> Function() handler;

  @override
  Future<List<KosModel>> fetchActiveKos() => handler();
}

KosModel _kos({
  required String id,
  String city = 'Denpasar',
  String district = 'Renon',
  String address = 'Jl. Melati No. 10',
  String type = 'putri',
  int price = 1500000,
  List<String> facilities = const ['WiFi', 'AC'],
  String status = 'tersedia',
  DateTime? deletedAt,
}) {
  return KosModel(
    id: id,
    ownerId: 'owner-$id',
    name: 'Kos $id',
    type: type,
    monthlyPrice: price,
    city: city,
    district: district,
    address: address,
    description: 'Kos nyaman',
    facilities: facilities,
    contactPhone: '081234567890',
    availableRooms: status == 'penuh' ? 0 : 2,
    status: status,
    photoUrls: const [],
    deletedAt: deletedAt,
  );
}

void main() {
  group('KosListProvider.searchKos', () {
    test('searches city, district, and address case-insensitively', () async {
      final matches = [
        _kos(
          id: 'city',
          city: 'Kota Denpasar',
          district: 'Abiansemal',
          address: 'Jalan Satu',
        ),
        _kos(
          id: 'district',
          city: 'Badung',
          district: 'Renon',
          address: 'Jalan Dua',
        ),
        _kos(
          id: 'address',
          city: 'Gianyar',
          district: 'Ubud',
          address: 'Jl. Melati',
        ),
      ];
      final provider = KosListProvider(
        repository: _FakeKosRepository(handler: () async => matches),
      );

      await provider.searchKos(query: 'DENPASAR');
      expect(provider.items.map((kos) => kos.id), ['city']);

      await provider.searchKos(query: 'renon');
      expect(provider.items.map((kos) => kos.id), ['district']);

      await provider.searchKos(query: 'jl. melati');
      expect(provider.items.map((kos) => kos.id), ['address']);

      expect(provider.searchQuery, 'jl. melati');
    });

    test(
      'combines area, max price, type, facilities, and active-only rules',
      () async {
        final repository = _FakeKosRepository(
          handler: () async => [
            _kos(id: 'match'),
            _kos(id: 'wrong-area', district: 'Sanur'),
            _kos(id: 'too-expensive', price: 2500000),
            _kos(id: 'wrong-type', type: 'putra'),
            _kos(id: 'missing-facility', facilities: const ['WiFi']),
            _kos(id: 'inactive', status: 'nonaktif'),
            _kos(id: 'archived', deletedAt: DateTime(2026, 1, 1)),
          ],
        );
        final provider = KosListProvider(repository: repository);

        await provider.searchKos(
          query: 'Jl. Melati',
          area: 'renon',
          maxMonthlyPrice: 2000000,
          type: 'PUTRI',
          facilities: const ['WiFi', 'AC'],
        );

        expect(provider.items.map((kos) => kos.id), ['match']);
        expect(provider.errorMessage, isNull);
      },
    );

    test('sets empty state when no kos matches', () async {
      final provider = KosListProvider(
        repository: _FakeKosRepository(handler: () async => [_kos(id: 'one')]),
      );

      await provider.searchKos(query: 'not found');

      expect(provider.items, isEmpty);
      expect(provider.isEmpty, isTrue);
      expect(provider.errorMessage, isNull);
    });

    test(
      'keeps the newest results when searches finish out of order',
      () async {
        final firstRequest = Completer<List<KosModel>>();
        final secondRequest = Completer<List<KosModel>>();
        var requestCount = 0;
        final provider = KosListProvider(
          repository: _FakeKosRepository(
            handler: () {
              requestCount++;
              return requestCount == 1
                  ? firstRequest.future
                  : secondRequest.future;
            },
          ),
        );

        final firstSearch = provider.searchKos(query: 'first');
        final secondSearch = provider.searchKos(query: 'second');
        secondRequest.complete([_kos(id: 'second', city: 'Second')]);
        await secondSearch;
        firstRequest.complete([_kos(id: 'first', city: 'First')]);
        await firstSearch;

        expect(provider.items.map((kos) => kos.id), ['second']);
        expect(provider.searchQuery, 'second');
      },
    );

    test('reports search failure and can retry the same criteria', () async {
      var shouldFail = true;
      final provider = KosListProvider(
        repository: _FakeKosRepository(
          handler: () async {
            if (shouldFail) {
              throw Exception('Network error');
            }
            return [_kos(id: 'match')];
          },
        ),
      );

      await provider.searchKos(query: 'Jl. Melati');

      expect(provider.items, isEmpty);
      expect(provider.errorMessage, isNotNull);
      expect(provider.isLoading, isFalse);

      shouldFail = false;
      await provider.loadKos();

      expect(provider.items.map((kos) => kos.id), ['match']);
      expect(provider.errorMessage, isNull);
    });
  });
}
