import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/notes_providers.dart';
import '../widgets/note_tile.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _searchController = TextEditingController();
  bool _isSyncing = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final offline = ref.read(forceOfflineProvider);
      final result = await ref
          .read(syncNotesProvider)
          .call(forceOffline: offline);

      if (!mounted) return;
      if (result.failure != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(result.failure!.message)));
        return;
      }

      ref.invalidate(notesProvider);
      ref.invalidate(dirtyCountProvider);
      final msg = result.syncedCount == 0
          ? 'Semua catatan sudah tersinkron.'
          : '${result.syncedCount} catatan berhasil disinkronkan.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _showAddNoteDialog() async {
    final result = await showDialog<({String title, String body})>(
      context: context,
      builder: (_) => const _AddNoteDialog(),
    );

    if (result != null) {
      final errorMsg = await ref
          .read(notesProvider.notifier)
          .addNote(title: result.title, body: result.body);
      if (errorMsg != null && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorMsg)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(filteredNotesProvider);
    final query = ref.watch(searchQueryProvider);
    final dirtyCount = ref.watch(
      dirtyCountProvider.select((s) => s.value ?? 0),
    );
    final isOffline = ref.watch(forceOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Notes'),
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
            tooltip: 'Sinkronkan catatan ($dirtyCount antrean)',
            onPressed: _isSyncing ? null : _handleSync,
            icon: Badge(
              isLabelVisible: dirtyCount > 0,
              label: Text('$dirtyCount'),
              child: _isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
            ),
          ),
          IconButton(
            key: const Key('open-ai-chat-button'),
            tooltip: 'Asisten AI',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => context.push('/ai-chat'),
          ),
          IconButton(
            tooltip: 'Posts Cache-First',
            icon: const Icon(Icons.article_outlined),
            onPressed: () => context.push('/posts'),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.errorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Mode Offline Aktif — catatan disimpan lokal (antrean sync: $dirtyCount).',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              key: const Key('notes-search-field'),
              controller: _searchController,
              onChanged: (value) =>
                  ref.read(searchQueryProvider.notifier).update(value),
              decoration: InputDecoration(
                hintText: 'Cari judul atau isi catatan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        key: const Key('notes-search-clear'),
                        tooltip: 'Bersihkan pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchQueryProvider.notifier).clear();
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(cleanErrorMessage(err), textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.invalidate(notesProvider),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (notes) {
                if (notes.isEmpty) {
                  if (query.trim().isNotEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_off, size: 48),
                            const SizedBox(height: 12),
                            Text(
                              'Tidak ada catatan yang cocok dengan "${query.trim()}".',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                ref.read(searchQueryProvider.notifier).clear();
                              },
                              child: const Text('Reset Pencarian'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return const Center(
                    child: Text('Belum ada catatan. Ketuk + untuk menambah.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return NoteTile(
                      note: note,
                      onTap: () {
                        if (note.id != null) {
                          context.push('/note/${note.id}');
                        }
                      },
                      onDelete: () async {
                        if (note.id == null) return;
                        final err = await ref
                            .read(notesProvider.notifier)
                            .deleteNote(note.id!);
                        if (err != null && context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(err)));
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add-note-fab'),
        onPressed: _showAddNoteDialog,
        tooltip: 'Tambah catatan',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _AddNoteDialog extends StatefulWidget {
  const _AddNoteDialog();

  @override
  State<_AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends State<_AddNoteDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catatan Baru'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('note-title-field'),
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Judul',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('note-body-field'),
            controller: _bodyController,
            decoration: const InputDecoration(
              labelText: 'Isi catatan',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('note-save-button'),
          onPressed: () => Navigator.of(context)
              .pop((title: _titleController.text, body: _bodyController.text)),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
