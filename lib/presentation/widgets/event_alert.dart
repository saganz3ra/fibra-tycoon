import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/game_state.dart';
import '../theme.dart';

/// Alerta de evento posicionado aleatoriamente na área do poste.
class EventAlertLayer extends ConsumerWidget {
  const EventAlertLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(gameControllerProvider.select((s) => s.pendingEvent));
    if (event == null) return const SizedBox.shrink();
    // Align só recebe toques onde o filho está: o resto da área continua
    // indo para o poste.
    return Align(
      alignment: Alignment(event.x * 2 - 1, event.y * 2 - 1),
      child: _AlertBadge(event: event),
    );
  }
}

class _AlertBadge extends ConsumerStatefulWidget {
  const _AlertBadge({required this.event});
  final PendingEvent event;

  @override
  ConsumerState<_AlertBadge> createState() => _AlertBadgeState();
}

class _AlertBadgeState extends ConsumerState<_AlertBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  )..repeat(reverse: true);

  late final Animation<double> _scale = Tween(begin: 0.94, end: 1.06).animate(_pulse);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _resolve() {
    final settings = ref.read(gameControllerProvider).settings;
    if (settings.hapticsEnabled) unawaited(HapticFeedback.mediumImpact());
    ref.read(gameControllerProvider.notifier).resolveEvent();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = widget.event.remainingSeconds.ceil();
    return ScaleTransition(
      scale: _scale,
      child: Semantics(
        button: true,
        label: '${widget.event.title}. Toque para resolver.',
        child: GestureDetector(
          onTap: _resolve,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, maxWidth: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.alert,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black45)],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.event.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${seconds}s', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
