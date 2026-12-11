import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/big_number.dart';
import '../animations/click_feedback.dart';
import '../animations/effects_layer.dart';
import '../animations/ladder_pole.dart';
import '../animations/screen_shake.dart';
import 'active_effects_bar.dart';
import 'event_alert.dart';
import 'money_counter.dart';

/// Área de clique: poste, escada, game feel, contador e alerta de evento.
///
/// Ordem do toque (a economia vem PRIMEIRO, feedback é só enfeite):
/// 1. controller.click() aplica o ganho na hora;
/// 2. animação, poeira, texto, tremor e vibração são disparados sem esperar
///    nada. Nenhum deles pode bloquear ou descartar um clique.
class PoleArea extends ConsumerStatefulWidget {
  const PoleArea({super.key});

  @override
  ConsumerState<PoleArea> createState() => _PoleAreaState();
}

class _PoleAreaState extends ConsumerState<PoleArea> {
  // GlobalKeys dão acesso imperativo às animações ("toca agora"), que é o
  // modelo natural para feedback de evento pontual.
  final GlobalKey<LadderPoleState> _ladderKey = GlobalKey();
  final GlobalKey<EffectsLayerState> _effectsKey = GlobalKey();
  final GlobalKey<ScreenShakeState> _shakeKey = GlobalKey();

  LadderAnimator? get _ladder => _ladderKey.currentState;

  void _onPointerDown(PointerDownEvent event, Size areaSize) {
    final gained = ref.read(gameControllerProvider.notifier).click();
    final settings = ref.read(gameControllerProvider).settings;

    final ladder = _ladder;
    if (ladder != null) {
      ladder.playHit();
      _effectsKey.currentState?.spawnDust(ladder.contactPoint(areaSize));
    }
    _effectsKey.currentState
        ?.spawnText(event.localPosition, '+${MoneyFormatter.currency(gained)}');
    if (settings.screenShakeEnabled) _shakeKey.currentState?.shake();
    if (settings.hapticsEnabled) unawaited(HapticFeedback.lightImpact());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return ClipRect(
          child: ScreenShake(
            key: _shakeKey,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Listener e não GestureDetector: dispara no pointer-down,
                // sem esperar o gesto ser reconhecido, e cada dedo conta.
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _onPointerDown(e, size),
                    child: Semantics(
                      button: true,
                      label: 'Poste. Toque para ganhar dinheiro.',
                      child: LadderPole(key: _ladderKey),
                    ),
                  ),
                ),
                Positioned.fill(child: EffectsLayer(key: _effectsKey)),
                const Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(child: Center(child: MoneyCounter())),
                ),
                const Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: IgnorePointer(child: ActiveEffectsBar()),
                ),
                // Por último = por cima: toques no alerta não viram clique.
                const Positioned.fill(child: EventAlertLayer()),
              ],
            ),
          ),
        );
      },
    );
  }
}
