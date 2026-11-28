import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';

class _FakeOwnerKosRepository implements OwnerKosRepository {
  _FakeOwnerKosRepository(KosModel kos) : items = [kos];

  List<KosModel> items;
  final List<KosWriteData> updates = [];
  final List<List<String>> retainedPhotos = [];

  @override
  Future<List<KosModel>> fetchMyKos() async => List.of(items);

  @override
  Future<KosModel> createKos(
    KosWriteData data, {
    List<XFile> photos = const [],
  }) async => throw UnimplementedError();

  @override
  Future<KosModel> updateKos(
    String kosId,
    KosWriteData data, {
    required List<String> retainedPhotoUrls,
    List<XFile> newPhotos = const [],
  }) async {
    updates.add(data);
    retainedPhotos.add(List.of(retainedPhotoUrls));
    final updated = _fromData(kosId, data, retainedPhotoUrls);
    items = [for (final item in items) if (item.id == kosId) updated else item];
    return updated;
  }

  @override
  Future<void> softDeleteKos(String kosId) async {
    items = items.where((item) => item.id != kosId).toList();
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<UserProfile?> loadCurrentProfile() async => UserProfile(
    id: 'owner-1',
    fullName: 'Owner Test',
    role: UserRole.owner,
  );

  @override
  Future<UserProfile?> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async => null;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async => (await loadCurrentProfile())!;

  @override
  Future<void> resendSignupConfirmation({required String email}) async {}

  @override
  Future<void> logout() async {}
}

class _FakeKosRepository implements KosRepository, KosDetailRepository {
  _FakeKosRepository(this.kos);

  final KosModel kos;

  @override
  Future<List<KosModel>> fetchActiveKos() async => [kos];

  @override
  Future<KosModel?> fetchKosDetail(String id) async =>
      id == kos.id && kos.isActiveForSeeker ? kos : null;
}

KosModel _kos({int rooms = 1, String status = 'tersedia'}) => KosModel(
  id: 'kos-1',
  ownerId: 'owner-1',
  name: 'Kos Melati',
  type: 'putri',
  monthlyPrice: 1500000,
  city: 'Denpasar',
  district: 'Renon',
  address: 'Jl. Melati',
  description: 'Kos nyaman',
  facilities: const ['WiFi'],
  contactPhone: '081234567890',
  availableRooms: rooms,
  status: status,
  photoUrls: const ['https://example.test/kos-1.jpg'],
);

KosModel _fromData(String id, KosWriteData data, List<String> photoUrls) =>
    KosModel(
      id: id,
      ownerId: 'owner-1',
      name: data.name,
      type: data.type,
      monthlyPrice: data.monthlyPrice,
      city: data.city,
      district: data.district,
      address: data.address,
      description: data.description,
      facilities: data.facilities.toList(),
      contactPhone: data.contactPhone,
      availableRooms: data.availableRooms,
      status: data.status,
      photoUrls: photoUrls,
    );

void main() {
  group('OwnerKosProvider.updateAvailableRooms', () {
    test('synchronizes zero and positive room counts with active status', () async {
      final repository = _FakeOwnerKosRepository(_kos());
      final provider = OwnerKosProvider(repository: repository);
      await provider.loadMyKos();

      expect(await provider.updateAvailableRooms('kos-1', 0), isTrue);
      expect(provider.items.single.availableRooms, 0);
      expect(provider.items.single.status, 'penuh');
      expect(repository.updates.last.availableRooms, 0);
      expect(repository.updates.last.status, 'penuh');
      expect(repository.retainedPhotos.single, _kos().photoUrls);

      expect(await provider.updateAvailableRooms('kos-1', 3), isTrue);
      expect(provider.items.single.availableRooms, 3);
      expect(provider.items.single.status, 'tersedia');
      expect(repository.updates.last.status, 'tersedia');
    });

    test('rejects negative values and keeps Nonaktif unchanged', () async {
      final repository = _FakeOwnerKosRepository(
        _kos(rooms: 0, status: 'nonaktif'),
      );
      final provider = OwnerKosProvider(repository: repository);
      await provider.loadMyKos();

      expect(await provider.updateAvailableRooms('kos-1', -1), isFalse);
      expect(provider.errorMessage, contains('tidak boleh negatif'));
      expect(repository.updates, isEmpty);

      expect(await provider.updateAvailableRooms('kos-1', 2), isTrue);
      expect(provider.items.single.availableRooms, 2);
      expect(provider.items.single.status, 'nonaktif');
    });
  });

  testWidgets('Owner dashboard controls update count and status immediately', (
    tester,
  ) async {
    final repository = _FakeOwnerKosRepository(_kos());
    final ownerProvider = OwnerKosProvider(repository: repository);
    final authProvider = AuthProvider(repository: _FakeAuthRepository());
    await authProvider.loadSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppStatus>.value(
            value: const AppStatus(supabaseConfigured: true),
          ),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<OwnerKosProvider>.value(value: ownerProvider),
        ],
        child: const MaterialApp(home: OwnerDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('owner-room-decrease-kos-1')));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('owner-room-increase-kos-1')));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);
  });

  testWidgets('Seeker list and detail clearly show available room counts', (
    tester,
  ) async {
    final kos = _kos(rooms: 2);
    final repository = _FakeKosRepository(kos);

    await tester.pumpWidget(
      KosFinderApp(
        status: const AppStatus(supabaseConfigured: true),
        kosRepository: repository,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sisa kamar: 2'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppStatus>.value(
            value: const AppStatus(supabaseConfigured: true),
          ),
          ChangeNotifierProvider(
            create: (_) => KosListProvider(repository: repository),
          ),
        ],
        child: const MaterialApp(home: KosDetailScreen(kosId: 'kos-1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kos Putri • Sisa kamar: 2'), findsOneWidget);
  });
}
