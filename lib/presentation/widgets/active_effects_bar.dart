import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../format.dart';

/// Chips dos bônus temporários ativos, com tempo restante (RF11).
class ActiveEffectsBar extends ConsumerWidget {
  const ActiveEffectsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effects = ref.watch(gameControllerProvider.select((s) => s.activeEffects));
    if (effects.isEmpty) return const SizedBox.shrink();
    final catalog = ref.watch(catalogProvider);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final e in effects)
          Chip(
            visualDensity: VisualDensity.compact,
            avatar: const Icon(Icons.bolt, size: 18),
            label: Text(
              '${formatFactor(e.effect.factor)} ${targetLabel(e.effect.target, catalog)}'
              ' · ${e.remainingSeconds.ceil()} s',
            ),
          ),
      ],
    );
  }
}
