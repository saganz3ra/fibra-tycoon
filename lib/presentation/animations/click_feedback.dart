import 'dart:ui';

/// Contrato da animação do clique (decisão D8).
///
/// A tela principal só conhece esta interface. Hoje a implementação é um
/// `AnimationController` desenhando com `CustomPainter`; trocar por Rive (ou
/// por um componente Flame) = escrever outra classe que implemente isto.
abstract interface class LadderAnimator {
  /// Escada bate no poste. Chamadas rápidas reiniciam a animação: nada de
  /// fila, nada de clique perdido.
  void playHit();

  /// Ponto de contato escada/poste, em coordenadas locais da área do poste.
  /// Usado para soltar a poeira no lugar certo.
  Offset contactPoint(Size areaSize);
}
