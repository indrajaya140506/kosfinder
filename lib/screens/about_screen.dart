import 'package:flutter/material.dart';

/// Halaman informasi aplikasi dan identitas pembuat sesuai AGENTS.md.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String creatorIdentity =
      '2455011001 - Komang Indrajaya Darmawiguna';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KosFinder',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('Versi 1.0.0'),
            SizedBox(height: 16),
            Text(
              'Aplikasi Android untuk membantu Seeker mencari dan '
              'membandingkan tempat kos serta membantu Owner mengelola '
              'informasi kosnya.',
            ),
            Divider(height: 32),
            Text(
              'Dibuat oleh:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 4),
            Text(creatorIdentity),
          ],
        ),
      ),
    );
  }
}
