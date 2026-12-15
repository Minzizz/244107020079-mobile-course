import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/posts_providers.dart';

class PostsPage extends ConsumerWidget {
  const PostsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(cachedPostsProvider);
    final isOffline = ref.watch(forceOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Posts (Cache-First)'),
        actions: [
          IconButton(
            tooltip: isOffline
                ? 'Simulasi Offline: ON'
                : 'Simulasi Offline: OFF',
            icon: Icon(
              isOffline ? Icons.cloud_off : Icons.cloud_done_outlined,
              color: isOffline ? Theme.of(context).colorScheme.error : null,
            ),
            onPressed: () => ref.read(forceOfflineProvider.notifier).toggle(),
          ),
          IconButton(
            tooltip: 'Refresh dari server',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final err = await ref
                  .read(cachedPostsProvider.notifier)
                  .manualRefresh();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Data diperbarui dari server dan disimpan ke cache.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.secondaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Mode Offline Aktif — menampilkan data cache SQLite.',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          Expanded(
            child: postsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(cleanErrorMessage(err)),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.invalidate(cachedPostsProvider),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (posts) {
                if (posts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Belum ada data cache lokal. Pastikan online lalu tekan refresh.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => ref
                                .read(cachedPostsProvider.notifier)
                                .manualRefresh(),
                            child: const Text('Muat Sekarang'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: posts.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final post = posts[index];
                    return ListTile(
                      leading: CircleAvatar(child: Text('${post.id}')),
                      title: Text(
                        post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        post.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
