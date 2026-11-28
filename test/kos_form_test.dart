import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';

class _FakeOwnerKosRepository implements OwnerKosRepository {
  _FakeOwnerKosRepository({List<KosModel> items = const []})
    : items = List.of(items);

  final List<KosModel> items;
  final List<String> deletedIds = [];
  KosWriteData? createdData;
  KosWriteData? updatedData;
  List<XFile> createdPhotos = const [];
  List<XFile> updatedPhotos = const [];
  List<String> retainedPhotoUrls = const [];
  int createCallCount = 0;
  int updateCallCount = 0;

  @override
  Future<List<KosModel>> fetchMyKos() async => List.of(items);

  @override
  Future<KosModel> createKos(
    KosWriteData data, {
    List<XFile> photos = const [],
  }) async {
    createCallCount++;
    createdData = data;
    createdPhotos = photos;
    final kos = _fromData(
      id: 'created',
      data: data,
      photoUrls: photos.map((photo) => 'local://${photo.name}').toList(),
    );
    items.insert(0, kos);
    return kos;
  }

  @override
  Future<KosModel> updateKos(
    String kosId,
    KosWriteData data, {
    required List<String> retainedPhotoUrls,
    List<XFile> newPhotos = const [],
  }) async {
    updateCallCount++;
    updatedData = data;
    this.retainedPhotoUrls = retainedPhotoUrls;
    updatedPhotos = newPhotos;
    final kos = _fromData(
      id: kosId,
      data: data,
      photoUrls: [
        ...retainedPhotoUrls,
        ...newPhotos.map((photo) => 'local://${photo.name}'),
      ],
    );
    final index = items.indexWhere((item) => item.id == kosId);
    if (index == -1) {
      items.add(kos);
    } else {
      items[index] = kos;
    }
    return kos;
  }

  @override
  Future<void> softDeleteKos(String kosId) async {
    deletedIds.add(kosId);
    items.removeWhere((item) => item.id == kosId);
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<UserProfile?> loadCurrentProfile() async =>
      UserProfile(id: 'owner-1', fullName: 'Owner Test', role: UserRole.owner);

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

KosModel _fromData({
  required String id,
  required KosWriteData data,
  List<String> photoUrls = const [],
}) => KosModel(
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

KosModel _kos({String id = 'kos-1', String status = 'nonaktif'}) => KosModel(
  id: id,
  ownerId: 'owner-1',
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
  status: status,
  photoUrls: const [
    'https://example.test/storage/v1/object/public/kos-photos/owner-1/kos-1/photo.jpg',
  ],
);

List<XFile> _photos(int count) => List.generate(
  count,
  (index) => XFile.fromData(Uint8List(0), name: 'foto-$index.jpg'),
);

Future<void> _openForm(
  WidgetTester tester, {
  required OwnerKosProvider provider,
  KosModel? kos,
  KosPhotoPicker? pickImages,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<OwnerKosProvider>.value(
      value: provider,
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) =>
                        KosFormScreen(kos: kos, pickImages: pickImages),
                  ),
                );
              },
              child: const Text('Buka Form'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka Form'));
  await tester.pumpAndSettle();
}

Future<void> _fillRequiredFields(WidgetTester tester) async {
  const fields = {
    'kos-name-field': 'Kos Melati',
    'kos-price-field': '1500000',
    'kos-city-field': 'Denpasar',
    'kos-district-field': 'Renon',
    'kos-address-field': 'Jl. Melati No. 1',
    'kos-description-field': 'Kos nyaman dekat kampus.',
    'kos-facilities-field': 'WiFi, AC',
    'kos-phone-field': '081234567890',
    'kos-available-rooms-field': '2',
  };
  for (final entry in fields.entries) {
    final finder = find.byKey(ValueKey(entry.key));
    await tester.ensureVisible(finder);
    await tester.enterText(finder, entry.value);
  }
}

void main() {
  group('KosFormScreen', () {
    testWidgets('validates required fields before saving', (tester) async {
      final repository = _FakeOwnerKosRepository();
      final provider = OwnerKosProvider(repository: repository);
      await _openForm(tester, provider: provider);

      final submit = find.byKey(const ValueKey('kos-form-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Nama kos wajib diisi.'), findsOneWidget);
      expect(find.text('Masukkan angka lebih dari 0.'), findsOneWidget);
      expect(repository.createCallCount, 0);
    });

    testWidgets('limits selected photos and submits a valid new kos', (
      tester,
    ) async {
      final repository = _FakeOwnerKosRepository();
      final provider = OwnerKosProvider(repository: repository);
      int? requestedLimit;
      await _openForm(
        tester,
        provider: provider,
        pickImages: ({int? limit}) async {
          requestedLimit = limit;
          return _photos(7);
        },
      );

      final addPhotos = find.byKey(const ValueKey('kos-add-photo'));
      await tester.ensureVisible(addPhotos);
      await tester.tap(addPhotos);
      await tester.pumpAndSettle();
      expect(requestedLimit, 5);
      expect(find.text('Foto (5/5)'), findsOneWidget);

      await _fillRequiredFields(tester);
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      final submit = find.byKey(const ValueKey('kos-form-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(repository.createCallCount, 1);
      expect(repository.createdData?.name, 'Kos Melati');
      expect(repository.createdData?.monthlyPrice, 1500000);
      expect(repository.createdData?.facilities, ['WiFi', 'AC']);
      expect(repository.createdPhotos, hasLength(5));
      expect(find.text('Buka Form'), findsOneWidget);
    });

    testWidgets('loads saved fields and updates a kos status', (tester) async {
      final original = _kos();
      final repository = _FakeOwnerKosRepository(items: [original]);
      final provider = OwnerKosProvider(repository: repository);
      await _openForm(tester, provider: provider, kos: original);

      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('kos-name-field')))
            .controller
            ?.text,
        'Kos Melati',
      );
      expect(find.text('Foto tersimpan 1'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('kos-status-field')),
      );
      await tester.tap(find.byKey(const ValueKey('kos-status-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tersedia').last);
      await tester.pumpAndSettle();

      final submit = find.byKey(const ValueKey('kos-form-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(repository.updateCallCount, 1);
      expect(repository.updatedData?.status, 'tersedia');
      expect(repository.retainedPhotoUrls, original.photoUrls);
      expect(find.text('Buka Form'), findsOneWidget);
    });
  });

  group('OwnerDashboardScreen', () {
    testWidgets('shows nonaktif kos and asks before soft deleting', (
      tester,
    ) async {
      final kos = _kos();
      final repository = _FakeOwnerKosRepository(items: [kos]);
      final ownerKosProvider = OwnerKosProvider(repository: repository);
      final authProvider = AuthProvider(repository: _FakeAuthRepository());
      await authProvider.loadSession();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppStatus>.value(
              value: const AppStatus(supabaseConfigured: true),
            ),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<OwnerKosProvider>.value(
              value: ownerKosProvider,
            ),
          ],
          child: const MaterialApp(home: OwnerDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Nonaktif'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('archive-kos-kos-1')));
      await tester.pumpAndSettle();
      expect(find.text('Arsipkan kos?'), findsOneWidget);
      expect(repository.deletedIds, isEmpty);

      await tester.tap(find.byKey(const ValueKey('confirm-archive-kos')));
      await tester.pumpAndSettle();
      expect(repository.deletedIds, ['kos-1']);
      expect(find.byKey(const ValueKey('owner-kos-empty')), findsOneWidget);
    });

    testWidgets('shows empty state when the Owner has no kos', (tester) async {
      final repository = _FakeOwnerKosRepository();
      final ownerKosProvider = OwnerKosProvider(repository: repository);
      final authProvider = AuthProvider(repository: _FakeAuthRepository());
      await authProvider.loadSession();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppStatus>.value(
              value: const AppStatus(supabaseConfigured: true),
            ),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<OwnerKosProvider>.value(
              value: ownerKosProvider,
            ),
          ],
          child: const MaterialApp(home: OwnerDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('owner-kos-empty')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner-add-kos')), findsOneWidget);
    });
  });
}
