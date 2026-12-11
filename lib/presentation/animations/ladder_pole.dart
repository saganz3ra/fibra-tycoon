import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'click_feedback.dart';
import 'pole_geometry.dart';

/// Poste + escada desenhados em código (arte placeholder, pronta para trocar
/// por assets ou Rive).
///
/// A escada gira em torno do PÉ. Em repouso está encostada no poste; a cada
/// toque ela afasta ~18° e volta batendo, com um quique curto. Como a
/// animação começa e termina encostada, `forward(from: 0)` reinicia sem
/// "teleporte" visual quando os cliques são rápidos.
class LadderPole extends StatefulWidget {
  const LadderPole({super.key});

  @override
  State<LadderPole> createState() => LadderPoleState();
}

class LadderPoleState extends State<LadderPole>
    with SingleTickerProviderStateMixin
    implements LadderAnimator {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  /// Ângulo de afastamento, em graus.
  late final Animation<double> _awayDegrees = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: 18.0).chain(CurveTween(curve: Curves.easeOut)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 18.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: 4.0).chain(CurveTween(curve: Curves.easeOut)),
      weight: 15,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 4.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
      weight: 20,
    ),
  ]).animate(_controller);

  @override
  void playHit() => _controller.forward(from: 0);

  @override
  Offset contactPoint(Size areaSize) => PoleGeometry(areaSize).contact;

  @override
  void dispose() {
    _controller.dispose(); // sem isto o Ticker vaza
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: a escada repinta a 60 fps durante o quique sem
    // obrigar o resto da tela a repintar junto.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _LadderPolePainter(_awayDegrees),
        size: Size.infinite,
      ),
    );
  }
}

class _LadderPolePainter extends CustomPainter {
  // Passar a animação como `repaint` faz o painter repintar sozinho a cada
  // frame, sem `setState` e sem reconstruir widgets.
  _LadderPolePainter(this.awayDegrees) : super(repaint: awayDegrees);

  final Animation<double> awayDegrees;

  @override
  void paint(Canvas canvas, Size size) {
    final geo = PoleGeometry(size);
    _paintBackground(canvas, size, geo);
    _paintPole(canvas, geo);
    _paintLadder(canvas, geo);
  }

  void _paintBackground(Canvas canvas, Size size, PoleGeometry geo) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.sky);
    canvas.drawRect(
      Rect.fromLTRB(0, geo.groundY, size.width, size.height),
      Paint()..color = AppColors.ground,
    );
  }

  void _paintPole(Canvas canvas, PoleGeometry geo) {
    final pole = Paint()..color = AppColors.pole;
    canvas.drawRect(
      Rect.fromLTRB(geo.poleX - geo.poleWidth / 2, geo.poleTop,
          geo.poleX + geo.poleWidth / 2, geo.groundY),
      pole,
    );
    // Cruzeta.
    final armY = geo.poleTop + geo.poleWidth;
    canvas.drawRect(
      Rect.fromLTRB(geo.poleX - geo.poleWidth * 3, armY,
          geo.poleX + geo.poleWidth * 3, armY + geo.poleWidth * 0.6),
      pole,
    );
    // Cabos de fibra saindo da cruzeta.
    final cable = Paint()
      ..color = AppColors.fiber
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final left = Path()
      ..moveTo(geo.poleX - geo.poleWidth * 3, armY)
      ..quadraticBezierTo(geo.size.width * 0.25, armY + 30, -10, armY + 8);
    final right = Path()
      ..moveTo(geo.poleX + geo.poleWidth * 3, armY)
      ..quadraticBezierTo(geo.size.width * 0.9, armY + 24, geo.size.width + 10, armY + 6);
    canvas
      ..drawPath(left, cable)
      ..drawPath(right, cable);
    // CTO (caixa de terminação) presa ao poste.
    final ctoTop = geo.size.height * 0.42;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(geo.poleX + geo.poleWidth / 2, ctoTop, geo.poleWidth * 1.6,
            geo.poleWidth * 2.2),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF3A4A5E),
    );
  }

  void _paintLadder(Canvas canvas, PoleGeometry geo) {
    final angle = geo.contactAngle + awayDegrees.value * math.pi / 180;
    final length = geo.ladderLength;
    final halfWidth = geo.poleWidth * 0.9;

    canvas
      ..save()
      ..translate(geo.foot.dx, geo.foot.dy)
      // Eixo y da tela aponta para baixo: girar por -ângulo leva o eixo x
      // a apontar para cima-direita, na direção do poste.
      ..rotate(-angle);

    final rail = Paint()
      ..color = AppColors.ladder
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final rung = Paint()
      ..color = AppColors.ladder
      ..strokeWidth = 3;

    canvas
      ..drawLine(Offset(0, -halfWidth), Offset(length, -halfWidth), rail)
      ..drawLine(Offset(0, halfWidth), Offset(length, halfWidth), rail);
    const rungs = 9;
    for (var i = 1; i <= rungs; i++) {
      final x = length * i / (rungs + 1);
      canvas.drawLine(Offset(x, -halfWidth), Offset(x, halfWidth), rung);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LadderPolePainter oldDelegate) =>
      oldDelegate.awayDegrees != awayDegrees;
}
