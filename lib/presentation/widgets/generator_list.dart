import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/big_number.dart';
import '../../domain/definitions/models.dart';
import '../../domain/economy.dart';
import '../../domain/game_rules.dart';

IconData layerIcon(Layer layer) => switch (layer) {
      Layer.campo => Icons.construction,
      Layer.acesso => Icons.router,
      Layer.agregacao => Icons.hub,
      Layer.nucleo => Icons.dns,
      Layer.servicos => Icons.storage,
      Layer.backbone => Icons.cable,
      Layer.endgame => Icons.satellite_alt,
    };

class BuyModeSelector extends ConsumerWidget {
  const BuyModeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(buyAmountProvider);
    return SegmentedButton<BuyAmount>(
      showSelectedIcon: false,
      segments: [
        for (final a in BuyAmount.values)
          ButtonSegment(value: a, label: Text(a.label)),
      ],
      selected: {selected},
      onSelectionChanged: (s) => ref.read(buyAmountProvider.notifier).select(s.first),
    );
  }
}

/// Lista de geradores: os desbloqueados + 1 "teaser" do próximo.
class GeneratorList extends ConsumerWidget {
  const GeneratorList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    // `select` devolve um int: a lista só reconstrói quando um gerador novo
    // é desbloqueado, não a cada tick.
    final unlocked = ref.watch(gameControllerProvider.select((s) {
      var count = 0;
      for (final g in catalog.generators) {
        if (!isGeneratorUnlocked(g, s)) break;
        count++;
      }
      return count;
    }));
    final total = catalog.generators.length;
    final visible = unlocked < total ? unlocked + 1 : total;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      itemCount: visible,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final g = catalog.generators[i];
        return i < unlocked
            ? GeneratorTile(generator: g)
            : LockedGeneratorTile(generator: g);
      },
    );
  }
}

class GeneratorTile extends ConsumerWidget {
  const GeneratorTile({super.key, required this.generator});
  final GeneratorDef generator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = generator;
    final rules = ref.watch(rulesProvider);
    final catalog = ref.watch(catalogProvider);
    final amount = ref.watch(buyAmountProvider);

    // Cada `select` devolve um valor com == estrutural (int, double, record):
    // o tile só reconstrói quando o que ele MOSTRA muda.
    final owned = ref.watch(gameControllerProvider.select((s) => s.ownedOf(g.id)));
    final quote = ref.watch(gameControllerProvider.select((s) {
      final q = rules.quote(g, s, amount);
      return (count: q.count, cost: q.cost.value, affordable: q.affordable);
    }));
    final production = ref.watch(
        gameControllerProvider.select((s) => productionOf(g, s, catalog).value));

    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(child: Icon(layerIcon(g.layer))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${g.name}  ·  $owned',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(g.layer.label,
                      style: theme.textTheme.labelSmall?.copyWith(color: Colors.white54)),
                  const SizedBox(height: 2),
                  Text(
                    owned == 0
                        ? '${MoneyFormatter.rate(g.baseProduction)} cada'
                        : MoneyFormatter.rate(Money(production)),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: quote.affordable
                  ? () => ref
                      .read(gameControllerProvider.notifier)
                      .buyGenerator(g.id, amount)
                  : null,
              style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('+${quote.count}'),
                  Text(MoneyFormatter.currency(Money(quote.cost)),
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LockedGeneratorTile extends ConsumerWidget {
  const LockedGeneratorTile({super.key, required this.generator});
  final GeneratorDef generator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final req = generator.unlockRequirement;
    final catalog = ref.watch(catalogProvider);
    final requiredName =
        req == null ? '' : catalog.generator(req.generatorId)?.name ?? req.generatorId;
    return Opacity(
      opacity: 0.55,
      child: Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.lock)),
          title: const Text('???'),
          subtitle: Text(req == null
              ? 'Em breve'
              : 'Desbloqueia com ${req.quantity}× $requiredName'),
        ),
      ),
    );
  }
}
