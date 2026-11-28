import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'providers/auth_provider.dart';
import 'providers/kos_list_provider.dart';
import 'providers/owner_kos_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/kos_repository.dart';
import 'screens/kos_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final configured = AppConfig.isSupabaseConfigured();
  String? initError;

  if (configured) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
    } catch (e) {
      initError = 'Gagal menginisialisasi Supabase: $e';
    }
  }

  final status = AppStatus(
    supabaseConfigured: configured,
    initializationError: initError,
  );
  final authRepository = status.isReady
      ? SupabaseAuthRepository(client: Supabase.instance.client)
      : null;
  final kosRepository = SupabaseKosRepository(
    client: status.isReady ? Supabase.instance.client : null,
  );

  runApp(
    KosFinderApp(
      status: status,
      authRepository: authRepository,
      kosRepository: kosRepository,
      ownerKosRepository: kosRepository,
    ),
  );
}

/// Root widget aplikasi KosFinder dengan Provider.
class KosFinderApp extends StatelessWidget {
  const KosFinderApp({
    super.key,
    this.status = const AppStatus(supabaseConfigured: false),
    this.authRepository,
    this.kosRepository,
    this.ownerKosRepository,
  });

  final AppStatus status;
  final AuthRepository? authRepository;
  final KosRepository? kosRepository;
  final OwnerKosRepository? ownerKosRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppStatus>.value(value: status),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) {
            final provider = AuthProvider(
              repository: authRepository ?? SupabaseAuthRepository(),
            );
            if (authRepository != null) {
              unawaited(provider.loadSession());
            }
            return provider;
          },
        ),
        ChangeNotifierProvider<KosListProvider>(
          create: (_) => KosListProvider(
            repository: kosRepository ?? SupabaseKosRepository(),
          ),
        ),
        ChangeNotifierProvider<OwnerKosProvider>(
          create: (_) => OwnerKosProvider(
            repository: ownerKosRepository ?? SupabaseKosRepository(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'KosFinder',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const KosListScreen(),
      ),
    );
  }
}
