import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/kos_model.dart';
import '../providers/auth_provider.dart';
import '../providers/owner_kos_provider.dart';
import 'kos_form_screen.dart';
import 'kos_list_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<AppStatus>().isReady) {
        context.read<OwnerKosProvider>().loadMyKos();
      }
    });
  }

  Future<void> _logout() async {
    final provider = context.read<AuthProvider>();
    final succeeded = await provider.logout();
    if (!mounted || !succeeded) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const KosListScreen()),
      (_) => false,
    );
  }

  Future<void> _openForm({KosModel? kos}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(kos: kos),
      ),
    );
  }

  Future<void> _changeAvailableRooms(KosModel kos, int difference) async {
    await context.read<OwnerKosProvider>().updateAvailableRooms(
      kos.id,
      kos.availableRooms + difference,
    );
  }

  Future<void> _confirmArchive(KosModel kos) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Arsipkan kos?'),
        content: Text(
          '“${kos.name}” akan diarsipkan dan tidak tampil lagi kepada Seeker.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm-archive-kos'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await context.read<OwnerKosProvider>().softDeleteKos(kos.id);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final kosProvider = context.watch<OwnerKosProvider>();
    final errorMessage = kosProvider.errorMessage ?? authProvider.errorMessage;
    final hasKosError = kosProvider.errorMessage != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Owner'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: authProvider.isLoading ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('owner-add-kos'),
        onPressed: kosProvider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kos'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Selamat datang, ${authProvider.profile?.fullName ?? 'Owner'}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          if (errorMessage != null)
            MaterialBanner(
              content: Text(errorMessage),
              leading: const Icon(Icons.error_outline),
              actions: [
                TextButton(
                  onPressed: kosProvider.isLoading || authProvider.isLoading
                      ? null
                      : hasKosError
                      ? kosProvider.loadMyKos
                      : _logout,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          Expanded(child: _buildKosList(kosProvider)),
        ],
      ),
    );
  }

  Widget _buildKosList(OwnerKosProvider provider) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.items.isEmpty && provider.errorMessage != null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Daftar kos belum dapat dimuat. Tekan “Coba Lagi”.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (provider.items.isEmpty && provider.errorMessage == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.home_work_outlined, size: 56),
              SizedBox(height: 12),
              Text(
                'Anda belum memiliki kos.',
                key: ValueKey('owner-kos-empty'),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4),
              Text(
                'Pilih “Tambah Kos” untuk mulai mempromosikan kos Anda.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadMyKos,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: provider.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final kos = provider.items[index];
          return _OwnerKosCard(
            kos: kos,
            onEdit: provider.isLoading ? null : () => _openForm(kos: kos),
            onArchive: provider.isLoading
                ? null
                : () => _confirmArchive(kos),
            onDecreaseRooms: provider.isLoading || kos.availableRooms == 0
                ? null
                : () => _changeAvailableRooms(kos, -1),
            onIncreaseRooms: provider.isLoading
                ? null
                : () => _changeAvailableRooms(kos, 1),
          );
        },
      ),
    );
  }
}

class _OwnerKosCard extends StatelessWidget {
  const _OwnerKosCard({
    required this.kos,
    required this.onEdit,
    required this.onArchive,
    required this.onDecreaseRooms,
    required this.onIncreaseRooms,
  });

  final KosModel kos;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final VoidCallback? onDecreaseRooms;
  final VoidCallback? onIncreaseRooms;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = kos.status == 'nonaktif'
        ? colorScheme.outline
        : kos.status == 'penuh'
        ? colorScheme.error
        : colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.home_work_outlined,
                  color: colorScheme.primary,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kos.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text('${kos.district}, ${kos.city}'),
                      Text(kos.formattedMonthlyPrice),
                    ],
                  ),
                ),
                Container(
                  key: ValueKey('owner-kos-status-${kos.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    kos.statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                const Expanded(child: Text('Kamar tersedia')),
                IconButton(
                  key: ValueKey('owner-room-decrease-${kos.id}'),
                  tooltip: 'Kurangi kamar tersedia',
                  onPressed: onDecreaseRooms,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  kos.availableRooms.toString(),
                  key: ValueKey('owner-room-count-${kos.id}'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  key: ValueKey('owner-room-increase-${kos.id}'),
                  tooltip: 'Tambah kamar tersedia',
                  onPressed: onIncreaseRooms,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: ValueKey('edit-kos-${kos.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  key: ValueKey('archive-kos-${kos.id}'),
                  onPressed: onArchive,
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Arsipkan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
