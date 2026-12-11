import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';

/// Conquistas + configurações.
class MoreTab extends ConsumerWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final unlocked = ref.watch(gameControllerProvider.select((s) => s.achievements));
    final settings = ref.watch(gameControllerProvider.select((s) => s.settings));
    final controller = ref.read(gameControllerProvider.notifier);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Conquistas (${unlocked.length}/${catalog.achievements.length})',
            style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final a in catalog.achievements)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              unlocked.contains(a.id) ? Icons.emoji_events : Icons.lock_outline,
              color: unlocked.contains(a.id) ? Colors.amber : Colors.white38,
            ),
            title: Text(a.name),
            subtitle: Text(a.description),
          ),
        const Divider(height: 32),
        Text('Configurações', style: theme.textTheme.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Vibração'),
          value: settings.hapticsEnabled,
          onChanged: (v) =>
              controller.updateSettings(settings.copyWith(hapticsEnabled: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tremor de tela'),
          subtitle: const Text('Desligue se causar desconforto'),
          value: settings.screenShakeEnabled,
          onChanged: (v) =>
              controller.updateSettings(settings.copyWith(screenShakeEnabled: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Sons'),
          value: settings.soundEnabled,
          onChanged: (v) =>
              controller.updateSettings(settings.copyWith(soundEnabled: v)),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_forever),
          label: const Text('Apagar progresso'),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _confirmReset(context, ref),
        ),
        const SizedBox(height: 16),
        const Text(
          'Fibra Tycoon · nomes e equipamentos genéricos, sem relação com marcas reais.',
          style: TextStyle(color: Colors.white38, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apagar todo o progresso?'),
        content: const Text(
            'Isto apaga saldo, equipamentos, Ações e conquistas. Não dá para desfazer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apagar')),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(gameControllerProvider.notifier).resetGame();
    }
  }
}
