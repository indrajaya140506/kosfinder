import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/kos_list_provider.dart';

typedef LaunchUrlCallback = Future<bool> Function(Uri uri);

/// Menormalisasi nomor telepon Indonesia menjadi URI WhatsApp `wa.me`.
Uri? buildWhatsAppUri(String rawPhone, {String? kosName}) {
  final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) {
    return null;
  }

  final String normalized;
  if (digits.startsWith('0')) {
    normalized = '62${digits.substring(1)}';
  } else if (digits.startsWith('8')) {
    normalized = '62$digits';
  } else {
    normalized = digits;
  }

  final queryParameters = kosName != null && kosName.trim().isNotEmpty
      ? {'text': 'Halo, saya tertarik dengan $kosName di KosFinder.'}
      : null;

  return Uri.https('wa.me', '/$normalized', queryParameters);
}

/// Membentuk URI `tel:` dari nomor kontak Owner.
Uri? buildTelUri(String rawPhone) {
  final cleaned = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (cleaned.isEmpty) {
    return null;
  }
  return Uri(scheme: 'tel', path: cleaned);
}

/// Halaman detail informasi kos beserta galeri foto dan kontak WhatsApp Owner.
class KosDetailScreen extends StatefulWidget {
  const KosDetailScreen({super.key, required this.kosId, this.launchUrlFn});

  final String kosId;
  final LaunchUrlCallback? launchUrlFn;

  @override
  State<KosDetailScreen> createState() => _KosDetailScreenState();
}

class _KosDetailScreenState extends State<KosDetailScreen> {
  int _currentPhotoIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<KosListProvider>().loadKosDetail(widget.kosId);
    });
  }

  Future<void> _openUri(Uri? uri, String fallbackError) async {
    if (uri == null) {
      _showSnackBar('Nomor kontak Owner tidak valid.');
      return;
    }
    try {
      final launcher =
          widget.launchUrlFn ??
          (target) => launchUrl(target, mode: LaunchMode.externalApplication);
      final launched = await launcher(uri);
      if (!launched && mounted) {
        _showSnackBar(fallbackError);
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar(fallbackError);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosListProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kos')),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, KosListProvider provider) {
    if (provider.isDetailLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.isDetailUnavailable) {
      return _DetailStatusView(
        icon: Icons.block_outlined,
        message: 'Kos tidak tersedia atau sudah dinonaktifkan oleh pemilik.',
        onBack: () => Navigator.of(context).maybePop(),
      );
    }

    if (provider.detailErrorMessage != null) {
      return _DetailStatusView(
        icon: Icons.wifi_off_outlined,
        message: provider.detailErrorMessage!,
        onRetry: () => provider.loadKosDetail(widget.kosId),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }

    final kos = provider.selectedKos;
    if (kos == null) {
      return _DetailStatusView(
        icon: Icons.home_work_outlined,
        message: 'Data detail kos belum tersedia.',
        onRetry: () => provider.loadKosDetail(widget.kosId),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }

    final photos = kos.photoUrls.take(5).toList();
    final theme = Theme.of(context);
    final isFull = kos.isFull;
    final badgeColor = isFull ? Colors.red.shade100 : Colors.teal.shade100;
    final badgeTextColor = isFull ? Colors.red.shade900 : Colors.teal.shade900;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PhotoGallery(
            photos: photos,
            currentIndex: _currentPhotoIndex,
            onPageChanged: (index) =>
                setState(() => _currentPhotoIndex = index),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        kos.name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        kos.statusLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: badgeTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  kos.formattedMonthlyPrice,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Kos ${kos.typeLabel} • Sisa kamar: ${kos.availableRooms}',
                  style: theme.textTheme.bodyMedium,
                ),
                const Divider(height: 24),
                _SectionTitle('Alamat'),
                const SizedBox(height: 4),
                Text('${kos.address}, ${kos.district}, ${kos.city}'),
                const SizedBox(height: 16),
                _SectionTitle('Deskripsi'),
                const SizedBox(height: 4),
                Text(kos.description),
                const SizedBox(height: 16),
                _SectionTitle('Fasilitas'),
                const SizedBox(height: 8),
                kos.facilities.isEmpty
                    ? const Text('Belum ada informasi fasilitas.')
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kos.facilities
                            .map((item) => Chip(label: Text(item)))
                            .toList(),
                      ),
                const Divider(height: 24),
                _SectionTitle('Kontak Pemilik'),
                const SizedBox(height: 6),
                Text(kos.contactPhone, style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _openUri(
                          buildWhatsAppUri(kos.contactPhone, kosName: kos.name),
                          'Tidak dapat membuka WhatsApp.',
                        ),
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('Hubungi WhatsApp'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => _openUri(
                        buildTelUri(kos.contactPhone),
                        'Tidak dapat membuka aplikasi telepon.',
                      ),
                      icon: const Icon(Icons.phone_outlined),
                      label: const Text('Telepon'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoGallery extends StatelessWidget {
  const _PhotoGallery({
    required this.photos,
    required this.currentIndex,
    required this.onPageChanged,
  });

  final List<String> photos;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final containerColor = Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest;

    if (photos.isEmpty) {
      return Container(
        height: 200,
        width: double.infinity,
        color: containerColor,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.home_work_outlined, size: 48),
            SizedBox(height: 8),
            Text('Belum ada foto kos'),
          ],
        ),
      );
    }

    return SizedBox(
      height: 220,
      width: double.infinity,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: photos.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              return Container(
                color: containerColor,
                child: Image.network(
                  photos[index],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              );
            },
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${currentIndex + 1} / ${photos.length}',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _DetailStatusView extends StatelessWidget {
  const _DetailStatusView({
    required this.icon,
    required this.message,
    this.onRetry,
    required this.onBack,
  });

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback onBack;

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
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              children: [
                if (onRetry != null)
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Coba Lagi'),
                  ),
                OutlinedButton(onPressed: onBack, child: const Text('Kembali')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
