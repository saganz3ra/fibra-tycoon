import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme.dart';

class _Particle {
  _Particle(this.position, this.velocity, this.radius);
  Offset position;
  Offset velocity;
  final double radius;
  double age = 0;
  static const double life = 0.6;
}

class _FloatingText {
  _FloatingText(this.origin, this.painter);
  final Offset origin;
  final TextPainter painter;
  double age = 0;
  static const double life = 0.9;
}

/// Camada de partículas de poeira e textos flutuantes "+R$ X".
///
/// Escolhas de performance:
/// - Um único [Ticker] para tudo, que só roda enquanto houver algo vivo
///   (parado = zero custo de bateria).
/// - Pinta via `CustomPainter` com `repaint:` em vez de `setState`, então
///   nenhum widget é reconstruído por frame.
/// - Limites de quantidade: clique frenético não cria milhares de objetos.
/// - `TextPainter` é montado uma vez por texto e descartado ao sair.
class EffectsLayer extends StatefulWidget {
  const EffectsLayer({super.key});

  @override
  State<EffectsLayer> createState() => EffectsLayerState();
}

class EffectsLayerState extends State<EffectsLayer>
    with SingleTickerProviderStateMixin {
  static const int maxParticles = 80;
  static const int maxTexts = 16;

  final List<_Particle> _particles = [];
  final List<_FloatingText> _texts = [];
  final math.Random _random = math.Random();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);

  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  void spawnDust(Offset at) {
    for (var i = 0; i < 8; i++) {
      if (_particles.length >= maxParticles) _particles.removeAt(0);
      final angle = math.pi + (_random.nextDouble() - 0.5) * math.pi * 0.9;
      final speed = 60 + _random.nextDouble() * 90;
      _particles.add(_Particle(
        at,
        Offset(math.cos(angle) * speed, math.sin(angle) * speed - 40),
        1.5 + _random.nextDouble() * 2.5,
      ));
    }
    _ensureRunning();
  }

  void spawnText(Offset at, String text) {
    if (_texts.length >= maxTexts) _texts.removeAt(0).painter.dispose();
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: AppColors.accent,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final jitter = (_random.nextDouble() - 0.5) * 30;
    _texts.add(_FloatingText(at.translate(jitter, 0), painter));
    _ensureRunning();
  }

  void _ensureRunning() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;

    for (final p in _particles) {
      p
        ..age += dt
        ..velocity = p.velocity.translate(0, 260 * dt) // gravidade
        ..position = p.position + p.velocity * dt;
    }
    _particles.removeWhere((p) => p.age >= _Particle.life);

    for (final t in _texts) {
      t.age += dt;
    }
    _texts.removeWhere((t) {
      final dead = t.age >= _FloatingText.life;
      if (dead) t.painter.dispose();
      return dead;
    });

    _frame.value++;
    if (_particles.isEmpty && _texts.isEmpty) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final t in _texts) {
      t.painter.dispose();
    }
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _EffectsPainter(_particles, _texts, _frame),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _EffectsPainter extends CustomPainter {
  _EffectsPainter(this.particles, this.texts, Listenable repaint)
      : super(repaint: repaint);

  final List<_Particle> particles;
  final List<_FloatingText> texts;

  @override
  void paint(Canvas canvas, Size size) {
    final dust = Paint();
    for (final p in particles) {
      final fade = 1 - p.age / _Particle.life;
      dust.color = const Color(0xFFD9C7A3).withValues(alpha: fade.clamp(0.0, 1.0));
      canvas.drawCircle(p.position, p.radius, dust);
    }
    for (final t in texts) {
      final progress = t.age / _FloatingText.life;
      final offset = t.origin.translate(-t.painter.width / 2, -60 * progress - 20);
      final opacity = (1 - progress).clamp(0.0, 1.0);
      canvas.saveLayer(
        offset & t.painter.size,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
      t.painter.paint(canvas, offset);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_EffectsPainter oldDelegate) => false;
}
