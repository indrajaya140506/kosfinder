import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeOwnerKosRepository implements OwnerKosRepository {
  Exception? failure;
  int createCallCount = 0;
  List<XFile>? receivedPhotos;
  KosModel? kos;

  @override
  Future<List<KosModel>> fetchMyKos() async {
    if (failure != null) throw failure!;
    return kos == null ? [] : [kos!];
  }

  @override
  Future<KosModel> createKos(
    KosWriteData data, {
    List<XFile> photos = const [],
  }) async {
    createCallCount++;
    receivedPhotos = photos;
    if (failure != null) throw failure!;
    return kos ?? _kos('created');
  }

  @override
  Future<KosModel> updateKos(
    String kosId,
    KosWriteData data, {
    required List<String> retainedPhotoUrls,
    List<XFile> newPhotos = const [],
  }) async {
    if (failure != null) throw failure!;
    return kos ?? _kos(kosId);
  }

  @override
  Future<void> softDeleteKos(String kosId) async {
    if (failure != null) throw failure!;
  }
}

KosWriteData _validData() => KosWriteData(
  name: 'Kos Melati',
  type: 'putri',
  monthlyPrice: 1500000,
  city: 'Denpasar',
  district: 'Renon',
  address: 'Jl. Melati',
  description: 'Kos nyaman',
  facilities: const ['WiFi', 'AC'],
  contactPhone: '081234567890',
  availableRooms: 2,
  status: 'tersedia',
);

KosModel _kos(String id) => KosModel(
  id: id,
  ownerId: 'owner-1',
  name: 'Kos $id',
  type: 'putri',
  monthlyPrice: 1500000,
  city: 'Denpasar',
  district: 'Renon',
  address: 'Jl. Melati',
  description: 'Kos nyaman',
  facilities: const ['WiFi', 'AC'],
  contactPhone: '081234567890',
  availableRooms: 2,
  status: 'tersedia',
  photoUrls: const [],
);

List<XFile> _photos(int count) => List.generate(
  count,
  (index) => XFile.fromData(Uint8List(0), name: 'photo-$index.jpg'),
);

void main() {
  group('OwnerKosProvider', () {
    test(
      'validates required fields and rejects more than five photos',
      () async {
        final repository = _FakeOwnerKosRepository();
        final provider = OwnerKosProvider(repository: repository);
        final invalidData = KosWriteData(
          name: ' ',
          type: 'putri',
          monthlyPrice: 1500000,
          city: 'Denpasar',
          district: 'Renon',
          address: 'Jl. Melati',
          description: 'Kos nyaman',
          facilities: const [],
          contactPhone: '081234567890',
          availableRooms: 2,
          status: 'tersedia',
        );

        expect(await provider.createKos(invalidData), isFalse);
        expect(provider.errorMessage, 'Nama kos wajib diisi.');

        expect(
          await provider.createKos(_validData(), photos: _photos(6)),
          isFalse,
        );
        expect(provider.errorMessage, 'Maksimal 5 foto untuk setiap kos.');
        expect(repository.createCallCount, 0);
      },
    );

    test('accepts five photos and updates the owned list', () async {
      final kos = _kos('created');
      final repository = _FakeOwnerKosRepository()..kos = kos;
      final provider = OwnerKosProvider(repository: repository);

      expect(
        await provider.createKos(_validData(), photos: _photos(5)),
        isTrue,
      );

      expect(repository.receivedPhotos, hasLength(5));
      expect(provider.items.map((item) => item.id), ['created']);
      expect(provider.errorMessage, isNull);
    });

    test(
      'surfaces RLS and connection failures without changing list state',
      () async {
        final repository = _FakeOwnerKosRepository()
          ..kos = _kos('existing')
          ..failure = const PostgrestException(
            message: 'permission denied',
            code: '42501',
          );
        final provider = OwnerKosProvider(repository: repository);
        await provider.loadMyKos();

        expect(provider.errorMessage, contains('RLS'));
        expect(provider.items, isEmpty);
        expect(provider.isLoading, isFalse);

        repository.failure = Exception('offline');
        await provider.loadMyKos();

        expect(provider.errorMessage, contains('Gagal memuat daftar kos'));
        expect(provider.isLoading, isFalse);
      },
    );
  });
}
