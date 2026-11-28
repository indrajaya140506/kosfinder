import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'providers/kos_list_provider.dart';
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

  runApp(
    KosFinderApp(
      status: status,
      kosRepository: status.isReady
          ? SupabaseKosRepository(client: Supabase.instance.client)
          : SupabaseKosRepository(),
    ),
  );
}

/// Root widget aplikasi KosFinder dengan Provider.
class KosFinderApp extends StatelessWidget {
  const KosFinderApp({
    super.key,
    this.status = const AppStatus(supabaseConfigured: false),
    this.kosRepository,
  });

  final AppStatus status;
  final KosRepository? kosRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppStatus>.value(value: status),
        ChangeNotifierProvider<KosListProvider>(
          create: (_) => KosListProvider(
            repository: kosRepository ?? SupabaseKosRepository(),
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
