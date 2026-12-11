import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/big_number.dart';

/// Contador de R$ que parece contínuo mesmo com a lógica a 10 Hz.
///
/// Entre dois ticks, mostra `saldo + R$/s × tempo desde o último tick`
/// (limitado a 150 ms para nunca "adiantar" demais). Quando o próximo tick
/// chega, o valor real substitui o interpolado e a diferença é invisível.
/// O Ticker só roda enquanto há produção.
class MoneyCounter extends ConsumerStatefulWidget {
  const MoneyCounter({super.key});

  @override
  ConsumerState<MoneyCounter> createState() => _MoneyCounterState();
}

class _MoneyCounterState extends ConsumerState<MoneyCounter>
    with SingleTickerProviderStateMixin {
  static const double _maxExtrapolation = 0.15;

  late final Ticker _ticker = createTicker((_) => setState(() {}));
  final Stopwatch _sinceUpdate = Stopwatch()..start();
  Money _base = Money.zero;
  Money _rate = Money.zero;

  @override
  void initState() {
    super.initState();
    _base = ref.read(gameControllerProvider).money;
    _rate = ref.read(productionProvider);

    // listenManual: reage a mudanças sem reconstruir este widget a cada
    // tick por conta própria (quem dita o ritmo é o Ticker).
    ref.listenManual<Money>(
      gameControllerProvider.select((s) => s.money),
      (previous, next) {
        _base = next;
        _sinceUpdate.reset();
        if (!_ticker.isActive) setState(() {});
      },
    );
    ref.listenManual<Money>(productionProvider, (previous, next) {
      _rate = next;
      _syncTicker();
    });
    _syncTicker();
  }

  void _syncTicker() {
    final shouldRun = _rate.isPositive;
    if (shouldRun && !_ticker.isActive) {
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _sinceUpdate.elapsedMicroseconds / Duration.microsecondsPerSecond;
    final extra = seconds < _maxExtrapolation ? seconds : _maxExtrapolation;
    final shown = _base + _rate * extra;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          MoneyFormatter.currency(shown),
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: Colors.white,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          MoneyFormatter.rate(_rate),
          style: theme.textTheme.titleSmall?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }
}
