import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/ai_providers.dart';

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _promptController = TextEditingController();

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _showApiKeyDialog() async {
    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Atur API Key Gemini'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kunci disimpan terenkripsi menggunakan flutter_secure_storage dan tidak pernah di-hardcode.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('ai-apikey-field'),
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Gemini API Key',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(apiKeyStoreProvider).clearApiKey();
              ref.invalidate(hasApiKeyProvider);
              if (ctx.mounted) Navigator.of(ctx).pop(false);
            },
            child: const Text('Hapus Key'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('ai-apikey-save'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await ref.read(apiKeyStoreProvider).saveApiKey(controller.text);
      ref.invalidate(hasApiKeyProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('API key disimpan ke secure storage.')),
        );
      }
    }
    controller.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = preset ?? _promptController.text;
    if (text.trim().isEmpty) return;
    if (preset == null) _promptController.clear();
    await ref.read(aiChatProvider.notifier).sendMessage(text);
    final err = ref.read(aiChatProvider).lastError;
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(aiChatProvider);
    final hasKey = ref.watch(hasApiKeyProvider).value ?? false;
    final quota = ref.watch(aiRepositoryProvider).remainingQuota;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten Catatan AI'),
        actions: [
          IconButton(
            key: const Key('ai-key-button'),
            tooltip: hasKey ? 'API Key Terpasang' : 'Atur API Key',
            icon: Icon(hasKey ? Icons.vpn_key : Icons.vpn_key_off_outlined),
            onPressed: _showApiKeyDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Privasi aktif: NIK, telepon, email, dan token disamarkan otomatis. Sisa kuota sesi: $quota.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (!hasKey)
            Container(
              key: const Key('ai-missing-key-banner'),
              width: double.infinity,
              color: Theme.of(context).colorScheme.secondaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Text(
                'API key belum diatur — pertanyaan akan memakai mode fallback lokal.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          Expanded(
            child: chatState.messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome, size: 48),
                          const SizedBox(height: 12),
                          const Text(
                            'Tanyakan ringkasan atau prioritas dari catatan Anda.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            children: [
                              ActionChip(
                                label: const Text('Ringkas catatan saya'),
                                onPressed: () => _send('Ringkas catatan saya'),
                              ),
                              ActionChip(
                                label: const Text('Prioritas hari ini'),
                                onPressed: () =>
                                    _send('Apa prioritas catatan saya?'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: chatState.messages.length,
                    itemBuilder: (context, index) {
                      final msg = chatState.messages[index];
                      return Align(
                        alignment: msg.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          constraints: const BoxConstraints(maxWidth: 320),
                          decoration: BoxDecoration(
                            color: msg.isUser
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (msg.isFallback)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    'Fallback Lokal',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  ),
                                ),
                              Text(msg.text),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (chatState.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: LinearProgressIndicator(),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('ai-prompt-field'),
                      controller: _promptController,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Tanya asisten AI...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('ai-send-button'),
                    onPressed: chatState.isLoading ? null : () => _send(),
                    icon: const Icon(Icons.send),
                    tooltip: 'Kirim',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
