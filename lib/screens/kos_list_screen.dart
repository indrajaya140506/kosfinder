import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/kos_model.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_list_provider.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'kos_detail_screen.dart';
import 'owner_dashboard_screen.dart';

/// Beranda utama Seeker untuk melihat daftar kos aktif tanpa login.
class KosListScreen extends StatefulWidget {
  const KosListScreen({super.key});

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final status = context.read<AppStatus>();
      final provider = context.read<KosListProvider>();
      if (status.isReady && !provider.hasLoaded && !provider.isLoading) {
        provider.loadKos();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AppStatus>();
    final authProvider = context.watch<AuthProvider?>();
    final provider = context.watch<KosListProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          if (authProvider == null || !authProvider.isAuthenticated)
            IconButton(
              icon: const Icon(Icons.login),
              tooltip: 'Masuk',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                );
              },
            ),
          if (authProvider?.isOwner ?? false)
            IconButton(
              icon: const Icon(Icons.dashboard_outlined),
              tooltip: 'Dashboard Owner',
              onPressed: () async {
                final kosProvider = context.read<KosListProvider>();
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OwnerDashboardScreen(),
                  ),
                );
                if (!mounted) return;
                await kosProvider.loadKos();
              },
            ),
          if (authProvider != null &&
              authProvider.isAuthenticated &&
              !authProvider.isOwner)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Keluar',
              onPressed: () => _logoutSeeker(authProvider),
            ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const AboutScreen()));
            },
          ),
        ],
      ),
      body: _buildBody(context, status, provider),
    );
  }

  Future<void> _logoutSeeker(AuthProvider provider) async {
    final succeeded = await provider.logout();
    if (!mounted || succeeded || provider.errorMessage == null) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(provider.errorMessage!)));
  }

  Widget _buildBody(
    BuildContext context,
    AppStatus status,
    KosListProvider provider,
  ) {
    if (!status.isReady) {
      return _StateMessageView(
        icon: Icons.settings_outlined,
        message:
            status.initializationError ??
            'Konfigurasi Supabase belum diisi melalui --dart-define.',
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('kos-search-field'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => _scheduleSearch(provider),
                  onSubmitted: (_) => _searchKos(provider),
                  decoration: const InputDecoration(
                    hintText: 'Cari kota, kecamatan, atau alamat',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Filter kos',
                icon: const Icon(Icons.tune),
                onPressed: () => _openFilters(provider),
              ),
            ],
          ),
        ),
        Expanded(child: _buildResults(context, provider)),
      ],
    );
  }

  Widget _buildResults(BuildContext context, KosListProvider provider) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return _StateMessageView(
        icon: Icons.wifi_off_outlined,
        message: provider.errorMessage!,
        actionLabel: 'Coba Lagi',
        onAction: provider.loadKos,
      );
    }

    if (provider.items.isEmpty) {
      final hasSearchCriteria =
          provider.searchQuery.isNotEmpty ||
          provider.selectedArea != null ||
          provider.maxMonthlyPrice != null ||
          provider.selectedType != null ||
          provider.selectedFacilities.isNotEmpty;
      if (hasSearchCriteria) {
        return _StateMessageView(
          icon: Icons.search_off_outlined,
          message: 'Kos tidak ditemukan',
          actionLabel: 'Hapus Pencarian/Filter',
          onAction: () {
            _searchController.clear();
            _searchKos(provider, filters: const _KosFilterValues());
          },
        );
      }

      return _StateMessageView(
        icon: Icons.home_work_outlined,
        message: 'Belum ada kos aktif yang tersedia saat ini.',
        actionLabel: 'Muat Ulang',
        onAction: provider.loadKos,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadKos,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: provider.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final kos = provider.items[index];
          return _KosCard(
            kos: kos,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KosDetailScreen(kosId: kos.id),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _scheduleSearch(KosListProvider provider) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        _searchKos(provider);
      }
    });
  }

  void _searchKos(KosListProvider provider, {_KosFilterValues? filters}) {
    _searchDebounce?.cancel();
    unawaited(
      provider.searchKos(
        query: _searchController.text,
        area: filters == null ? provider.selectedArea : filters.area,
        maxMonthlyPrice: filters == null
            ? provider.maxMonthlyPrice
            : filters.maxMonthlyPrice,
        type: filters == null ? provider.selectedType : filters.type,
        facilities: filters == null
            ? provider.selectedFacilities
            : filters.facilities,
      ),
    );
  }

  Future<void> _openFilters(KosListProvider provider) async {
    _searchDebounce?.cancel();
    final filters = await showModalBottomSheet<_KosFilterValues>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _KosFilterSheet(
        initialArea: provider.selectedArea,
        initialMaxMonthlyPrice: provider.maxMonthlyPrice,
        initialType: provider.selectedType,
        initialFacilities: provider.selectedFacilities,
        onApply: (value) => Navigator.of(sheetContext).pop(value),
      ),
    );

    if (mounted && filters != null) {
      _searchKos(provider, filters: filters);
    }
  }
}

class _KosFilterValues {
  const _KosFilterValues({
    this.area,
    this.maxMonthlyPrice,
    this.type,
    this.facilities = const [],
  });

  final String? area;
  final int? maxMonthlyPrice;
  final String? type;
  final List<String> facilities;
}

class _KosFilterSheet extends StatefulWidget {
  const _KosFilterSheet({
    required this.initialArea,
    required this.initialMaxMonthlyPrice,
    required this.initialType,
    required this.initialFacilities,
    required this.onApply,
  });

  final String? initialArea;
  final int? initialMaxMonthlyPrice;
  final String? initialType;
  final Set<String> initialFacilities;
  final ValueChanged<_KosFilterValues> onApply;

  @override
  State<_KosFilterSheet> createState() => _KosFilterSheetState();
}

class _KosFilterSheetState extends State<_KosFilterSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _areaController;
  late final TextEditingController _priceController;
  late final TextEditingController _facilitiesController;
  late String _selectedType;

  @override
  void initState() {
    super.initState();
    _areaController = TextEditingController(text: widget.initialArea ?? '');
    _priceController = TextEditingController(
      text: widget.initialMaxMonthlyPrice?.toString() ?? '',
    );
    _facilitiesController = TextEditingController(
      text: widget.initialFacilities.join(', '),
    );
    _selectedType = widget.initialType ?? 'all';
  }

  @override
  void dispose() {
    _areaController.dispose();
    _priceController.dispose();
    _facilitiesController.dispose();
    super.dispose();
  }

  void _submit({bool clear = false}) {
    if (!clear && !_formKey.currentState!.validate()) {
      return;
    }

    if (clear) {
      widget.onApply(const _KosFilterValues());
      return;
    }

    final rawPrice = _priceController.text.trim();
    widget.onApply(
      _KosFilterValues(
        area: _areaController.text.trim(),
        maxMonthlyPrice: rawPrice.isEmpty ? null : int.parse(rawPrice),
        type: _selectedType == 'all' ? null : _selectedType,
        facilities: _facilitiesController.text
            .split(',')
            .map((facility) => facility.trim())
            .where((facility) => facility.isNotEmpty)
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Filter Kos',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('filter-area-field'),
                  controller: _areaController,
                  decoration: const InputDecoration(
                    labelText: 'Kota atau kecamatan',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('filter-price-field'),
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga maksimum per bulan',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return null;
                    }
                    final price = int.tryParse(text);
                    if (price == null || price <= 0) {
                      return 'Masukkan harga berupa angka lebih dari 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const ValueKey('filter-type-field'),
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Jenis kos',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('Semua jenis')),
                    DropdownMenuItem(value: 'putra', child: Text('Putra')),
                    DropdownMenuItem(value: 'putri', child: Text('Putri')),
                    DropdownMenuItem(value: 'campur', child: Text('Campur')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedType = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('filter-facilities-field'),
                  controller: _facilitiesController,
                  decoration: const InputDecoration(
                    labelText: 'Fasilitas',
                    hintText: 'WiFi, AC',
                    helperText: 'Pisahkan beberapa fasilitas dengan koma.',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => _submit(clear: true),
                      child: const Text('Hapus Filter'),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _submit,
                      child: const Text('Terapkan Filter'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  const _KosCard({required this.kos, required this.onTap});

  final KosModel kos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFull = kos.isFull;
    final badgeColor = isFull ? Colors.red.shade100 : Colors.teal.shade100;
    final badgeTextColor = isFull ? Colors.red.shade900 : Colors.teal.shade900;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _KosThumbnail(photoUrl: kos.photoUrls.firstOrNull),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            kos.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            kos.statusLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: badgeTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kos ${kos.typeLabel} • ${kos.district}, ${kos.city}',
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      kos.formattedMonthlyPrice,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sisa kamar: ${kos.availableRooms}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KosThumbnail extends StatelessWidget {
  const _KosThumbnail({required this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 88,
        height: 88,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: url == null || url.isEmpty
            ? const Icon(Icons.home_outlined, size: 36)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined, size: 32),
              ),
      ),
    );
  }
}

class _StateMessageView extends StatelessWidget {
  const _StateMessageView({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
