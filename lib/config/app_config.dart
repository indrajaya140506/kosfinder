/// Konfigurasi aplikasi yang dibaca dari `--dart-define`.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Mengembalikan `true` jika URL dan anon key Supabase terisi dan valid.
  static bool isSupabaseConfigured({
    String url = supabaseUrl,
    String anonKey = supabaseAnonKey,
  }) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();
    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) {
      return false;
    }
    final uri = Uri.tryParse(trimmedUrl);
    return uri != null && uri.hasScheme && uri.host.isNotEmpty;
  }
}

/// Status konfigurasi dan inisialisasi aplikasi yang disediakan lewat Provider.
class AppStatus {
  const AppStatus({
    required this.supabaseConfigured,
    this.initializationError,
  });

  final bool supabaseConfigured;
  final String? initializationError;

  bool get isReady => supabaseConfigured && initializationError == null;
}
