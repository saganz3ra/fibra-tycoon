import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/big_number.dart';
import '../../domain/economy.dart';

/// Fusão/aquisição: vender o provedor por Ações (bônus permanente).
class PrestigeTab extends ConsumerWidget {
  const PrestigeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(gameControllerProvider.select((s) => (
          lifetime: s.lifetimeEarnings.value,
          shares: s.shares,
          gain: sharesToGain(s),
          sales: s.stats.prestigeCount,
        )));
    final theme = Theme.of(context);
    final currentBonus = (prestigeMultiplier(info.shares) - 1) * 100;
    final nextBonus = (prestigeMultiplier(info.shares + info.gain) - 1) * 100;
    final nextShareAt =
        earningsForShares(totalSharesFor(Money(info.lifetime)) + 1);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Fusão e aquisição', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Venda o provedor para um grupo maior. Você recomeça do zero, mas recebe '
          'Ações: cada uma dá +2% de produção para sempre.',
        ),
        const SizedBox(height: 16),
        _StatRow('Ganho total na vida', MoneyFormatter.currency(Money(info.lifetime))),
        _StatRow('Ações que você tem', '${info.shares} (+${currentBonus.toStringAsFixed(0)}%)'),
        _StatRow('Vendas realizadas', '${info.sales}'),
        _StatRow('Próxima Ação em', MoneyFormatter.currency(nextShareAt)),
        const Divider(height: 32),
        Text(
          info.gain > 0
              ? 'Vender agora rende ${info.gain} Ações (bônus total +${nextBonus.toStringAsFixed(0)}%).'
              : 'Ainda não compensa vender: nenhuma Ação nova.',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.handshake),
          label: const Text('Vender provedor'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: info.gain > 0 ? () => _confirm(context, ref, info.gain) : null,
        ),
        const SizedBox(height: 24),
        Text(
          'Ações = raiz cúbica do ganho total em trilhões. Dobrar suas Ações exige '
          'ganhar 8× mais: vender cedo demais rende pouco.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white60),
        ),
      ],
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref, int gain) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vender o provedor?'),
        content: Text(
          'Você recebe $gain Ações (+${gain * 2}% de produção permanente).\n\n'
          'Saldo, equipamentos e upgrades voltam a zero. Conquistas e Ações ficam.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Vender')),
        ],
      ),
    );
    if (ok ?? false) {
      ref.read(gameControllerProvider.notifier).prestige();
    }
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white70))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
