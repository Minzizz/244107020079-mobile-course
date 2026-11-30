import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../messaging/push_service.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({
    super.key,
    required this.firebaseReady,
    required this.pushService,
  });

  final bool firebaseReady;
  final PushService pushService;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  String _accessPreview = '-';
  String _fcmPreview = '-';
  bool _topicSubscribed = true;
  bool _permissionGranted = false;

  @override
  void initState() {
    super.initState();
    _loadTokenInfo();
    if (widget.firebaseReady) {
      _setupFcm();
    }
  }

  Future<void> _loadTokenInfo() async {
    final access = await ref.read(tokenStoreProvider).readAccess();
    if (!mounted) return;
    setState(() => _accessPreview = maskToken(access));
  }

  Future<void> _setupFcm() async {
    try {
      final granted = await widget.pushService.requestNotificationPermission();
      final token = await widget.pushService.initFcmToken(
        onToken: (newToken) async {
          // Simulasi pengiriman token ke endpoint backend POST /devices.
          // Jangan log token penuh di produksi.
          if (mounted) {
            setState(() => _fcmPreview = maskToken(newToken));
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _permissionGranted = granted;
        _fcmPreview = maskToken(token);
      });
    } catch (_) {
      // Tetap lanjut agar UI tidak crash bila layanan Google Play tidak tersedia.
    }
  }

  Future<void> _toggleTopic(bool value) async {
    setState(() => _topicSubscribed = value);
    if (!widget.firebaseReady) return;
    try {
      if (value) {
        await widget.pushService.subscribeTopic('pengumuman-kampus');
      } else {
        await widget.pushService.unsubscribeTopic('pengumuman-kampus');
      }
    } catch (_) {}
  }

  Future<void> _testRefreshToken() async {
    final store = ref.read(tokenStoreProvider);
    final refresh = await store.readRefresh();
    if (refresh == null || refresh.isEmpty) return;
    final renewed = await ref.read(authRepositoryProvider).refresh(refresh);
    await store.save(access: renewed, refresh: refresh);
    await _loadTokenInfo();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Access token diperbarui: ${maskToken(renewed)}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final announcements = const [
      ('1', 'Perubahan Jadwal Kuliah Mobile', 'Pindah ke Ruang A2 jam 13.00'),
      ('2', 'Pembayaran UKT Semester 5', 'Batas akhir tanggal 15 Oktober'),
      ('3', 'Jadwal UTS Praktikum', 'Silakan cek portal akademik masing-masing'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notify'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Autentikasi & Keamanan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('Access Token (terpotong): $_accessPreview'),
                  const SizedBox(height: 4),
                  Text(
                    widget.firebaseReady
                        ? 'FCM Token (terpotong): $_fcmPreview (Izin: ${_permissionGranted ? "Ya" : "Tidak"})'
                        : 'FCM: Firebase belum dikonfigurasi (tambahkan google-services.json)',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _testRefreshToken,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Simulasi Refresh Token'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.announcement('3')),
                        icon: const Icon(Icons.notifications),
                        label: const Text('Tes Deep Link /pengumuman/3'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Langganan Topik pengumuman-kampus'),
            subtitle: const Text('Broadcast pengumuman untuk seluruh mahasiswa'),
            value: _topicSubscribed,
            onChanged: _toggleTopic,
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Daftar Pengumuman',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ...announcements.map(
            (item) => Card(
              child: ListTile(
                leading: CircleAvatar(child: Text(item.$1)),
                title: Text(item.$2),
                subtitle: Text(item.$3),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.announcement(item.$1)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
