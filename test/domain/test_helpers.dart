import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/catalog.dart';
import 'package:fibra_tycoon/domain/definitions/models.dart';
import 'package:fibra_tycoon/domain/game_state.dart';

final GameCatalog standard = GameCatalog.standard();

GeneratorDef gen(String id) => standard.generator(id)!;

GameState stateWith({
  Map<String, int> owned = const {},
  Set<String> upgrades = const {},
  Money money = Money.zero,
  int shares = 0,
  List<ActiveEffect> effects = const [],
}) =>
    GameState(
      owned: owned,
      purchasedUpgrades: upgrades,
      money: money,
      shares: shares,
      activeEffects: effects,
    );

/// Igualdade relativa para valores grandes em ponto flutuante.
bool relativelyEqual(double a, double b, {double tolerance = 1e-9}) {
  if (a == b) return true;
  final scale = a.abs() > b.abs() ? a.abs() : b.abs();
  return (a - b).abs() / scale <= tolerance;
}
