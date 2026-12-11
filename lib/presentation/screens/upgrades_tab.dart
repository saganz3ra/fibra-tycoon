import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/big_number.dart';
import '../../domain/definitions/models.dart';

class UpgradesTab extends ConsumerWidget {
  const UpgradesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(rulesProvider);
    final catalog = ref.watch(catalogProvider);

    // A lista só reconstrói quando o CONJUNTO de disponíveis muda. A string
    // de ids é um truque barato para ter igualdade por valor (List não tem).
    final idsKey = ref.watch(gameControllerProvider
        .select((s) => rules.availableUpgrades(s).map((u) => u.id).join('|')));
    final ids = idsKey.isEmpty ? const <String>[] : idsKey.split('|');
    final installed =
        ref.watch(gameControllerProvider.select((s) => s.purchasedUpgrades.length));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Upgrades e sinergias',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('$installed instalados · ${ids.length} disponíveis',
                style: const TextStyle(color: Colors.white60)),
          ),
        ),
        if (ids.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nada novo por enquanto. Compre mais equipamentos para liberar upgrades.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverList.separated(
              itemCount: ids.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final upgrade = catalog.upgrade(ids[i]);
                return upgrade == null
                    ? const SizedBox.shrink()
                    : UpgradeTile(upgrade: upgrade);
              },
            ),
          ),
      ],
    );
  }
}

class UpgradeTile extends ConsumerWidget {
  const UpgradeTile({super.key, required this.upgrade});
  final UpgradeDef upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final affordable =
        ref.watch(gameControllerProvider.select((s) => s.money >= upgrade.cost));
    final (icon, tag) = switch (upgrade.kind) {
      UpgradeKind.thematic => (Icons.build_circle, 'Tecnologia'),
      UpgradeKind.tier => (Icons.trending_up, 'Patamar'),
      UpgradeKind.synergy => (Icons.link, 'Sinergia'),
    };
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(upgrade.name),
        subtitle: Text('$tag · ${upgrade.description}'),
        trailing: FilledButton(
          onPressed: affordable
              ? () => ref.read(gameControllerProvider.notifier).buyUpgrade(upgrade.id)
              : null,
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          child: Text(MoneyFormatter.currency(upgrade.cost)),
        ),
      ),
    );
  }
}
