import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Tremor curto e sutil (amplitude de poucos pixels, decai em ~180 ms).
class ScreenShake extends StatefulWidget {
  const ScreenShake({super.key, required this.child, this.amplitude = 3});

  final Widget child;
  final double amplitude;

  @override
  State<ScreenShake> createState() => ScreenShakeState();
}

class ScreenShakeState extends State<ScreenShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  void shake() => _controller.forward(from: 0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // `child` é passado ao AnimatedBuilder: só o Transform é refeito por
    // frame, a subárvore não é reconstruída.
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        if (t == 0 || t == 1) return child!;
        final decay = 1 - t;
        final dx = math.sin(t * math.pi * 7) * widget.amplitude * decay;
        final dy = math.cos(t * math.pi * 5) * widget.amplitude * 0.5 * decay;
        return Transform.translate(offset: Offset(dx, dy), child: child);
      },
    );
  }
}
