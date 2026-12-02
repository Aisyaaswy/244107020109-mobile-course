import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/monitoring/telemetry_service.dart';
import '../../../../routes.dart';

class AnnouncementPage extends ConsumerStatefulWidget {
  final String id;

  const AnnouncementPage({super.key, required this.id});

  @override
  ConsumerState<AnnouncementPage> createState() => _AnnouncementPageState();
}

class _AnnouncementPageState extends ConsumerState<AnnouncementPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemetryServiceProvider)
          .logAnnouncementViewed(announcementId: widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pengumuman'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              context.go(AppRoutes.home);
            },
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Menampilkan Pengumuman ID: ${widget.id}',
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
