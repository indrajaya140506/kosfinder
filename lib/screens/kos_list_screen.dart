import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/kos_model.dart';
import '../providers/kos_list_provider.dart';
import 'about_screen.dart';
import 'kos_detail_screen.dart';

/// Beranda utama Seeker untuk melihat daftar kos aktif tanpa login.
class KosListScreen extends StatefulWidget {
  const KosListScreen({super.key});

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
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
  Widget build(BuildContext context) {
    final status = context.watch<AppStatus>();
    final provider = context.watch<KosListProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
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
