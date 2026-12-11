import 'dart:math' as math;
import 'dart:ui';

/// Geometria do cenário, em função do tamanho da área. Fica separada do
/// painter para que a poeira (outra camada) saiba onde fica o contato.
class PoleGeometry {
  PoleGeometry(this.size)
      : groundY = size.height * 0.9,
        poleX = size.width * 0.66,
        poleWidth = math.max(10.0, size.width * 0.045),
        poleTop = size.height * 0.08 {
    contact = Offset(poleX - poleWidth / 2, size.height * 0.30);
    foot = Offset(poleX - size.width * 0.30, groundY);
    final dx = contact.dx - foot.dx;
    final dy = foot.dy - contact.dy;
    ladderLength = math.sqrt(dx * dx + dy * dy);
    contactAngle = math.atan2(dy, dx); // radianos a partir da horizontal
  }

  final Size size;
  final double groundY;
  final double poleX;
  final double poleWidth;
  final double poleTop;

  late final Offset contact;
  late final Offset foot;
  late final double ladderLength;
  late final double contactAngle;
}
