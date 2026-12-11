import '../big_number.dart';

/// Camadas da rede de um provedor, da última milha ao endgame.
///
/// A ordem importa: é a topologia real (campo -> acesso -> agregação -> núcleo
/// -> serviços -> backbone) e será usada pela mecânica futura de gargalo de
/// capacidade (produção efetiva = mínimo entre camadas).
enum Layer {
  campo('Campo'),
  acesso('Acesso'),
  agregacao('Agregação'),
  nucleo('Núcleo'),
  servicos('Serviços'),
  backbone('Backbone'),
  endgame('Endgame');

  const Layer(this.label);
  final String label;
}

/// Exige ter [quantity] unidades do gerador [generatorId].
class OwnsGenerator {
  const OwnsGenerator(this.generatorId, this.quantity);
  final String generatorId;
  final int quantity;
}

class GeneratorDef {
  const GeneratorDef({
    required this.id,
    required this.name,
    required this.description,
    required this.layer,
    required this.baseCost,
    required this.baseProduction,
    this.unlockRequirement,
  });

  final String id;
  final String name;
  final String description;
  final Layer layer;
  final Money baseCost;

  /// R$/s de UMA unidade, sem nenhum multiplicador.
  final Money baseProduction;

  /// `null` = disponível desde o início.
  final OwnsGenerator? unlockRequirement;

  /// Segundos para a 1ª unidade se pagar sem upgrades.
  double get basePaybackSeconds => baseCost.ratio(baseProduction);
}

// ---------------------------------------------------------------------------
// Alvos de efeitos (upgrades, sinergias, eventos)
// ---------------------------------------------------------------------------

/// Sobre o que um bônus age. `sealed` permite `switch` exaustivo: se um alvo
/// novo for criado, o compilador aponta todo lugar que precisa tratá-lo.
sealed class EffectTarget {
  const EffectTarget();

  /// Se este alvo afeta a produção do gerador [g].
  bool appliesToGenerator(GeneratorDef g);
}

class GeneratorTarget extends EffectTarget {
  const GeneratorTarget(this.generatorId);
  final String generatorId;
  @override
  bool appliesToGenerator(GeneratorDef g) => g.id == generatorId;
}

class LayerTarget extends EffectTarget {
  const LayerTarget(this.layer);
  final Layer layer;
  @override
  bool appliesToGenerator(GeneratorDef g) => g.layer == layer;
}

/// Toda a produção automática.
class GlobalTarget extends EffectTarget {
  const GlobalTarget();
  @override
  bool appliesToGenerator(GeneratorDef g) => true;
}

/// Só o clique (não afeta geradores).
class ClickTarget extends EffectTarget {
  const ClickTarget();
  @override
  bool appliesToGenerator(GeneratorDef g) => false;
}

// ---------------------------------------------------------------------------
// Upgrades
// ---------------------------------------------------------------------------

sealed class UpgradeEffect {
  const UpgradeEffect();
}

/// Multiplica a produção (ou o clique) do alvo por [factor].
class MultiplyEffect extends UpgradeEffect {
  const MultiplyEffect(this.target, this.factor);
  final EffectTarget target;
  final double factor;
}

/// Liga a sinergia [synergyId].
class ActivateSynergyEffect extends UpgradeEffect {
  const ActivateSynergyEffect(this.synergyId);
  final String synergyId;
}

/// O clique passa a render também [fraction] da produção por segundo.
class ClickFromProductionEffect extends UpgradeEffect {
  const ClickFromProductionEffect(this.fraction);
  final double fraction;
}

enum UpgradeKind { thematic, tier, synergy }

class UpgradeDef {
  const UpgradeDef({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.effect,
    required this.kind,
    this.requirement,
  });

  final String id;
  final String name;
  final String description;
  final Money cost;
  final UpgradeEffect effect;
  final UpgradeKind kind;
  final OwnsGenerator? requirement;
}

// ---------------------------------------------------------------------------
// Sinergias
// ---------------------------------------------------------------------------

/// "+[bonusPerUnit] no alvo para cada unidade da fonte", com teto opcional.
///
/// Ex.: Synergy(source: Switch L3, target: OLT, bonusPerUnit: 0.02) = +2% nas
/// OLTs por switch de agregação. O bônus é somado (aditivo) com outras
/// sinergias do mesmo alvo; ver `economy.dart`.
class Synergy {
  const Synergy({
    required this.id,
    required this.name,
    required this.sourceId,
    required this.target,
    required this.bonusPerUnit,
    this.cap,
  });

  final String id;
  final String name;
  final String sourceId;
  final EffectTarget target;
  final double bonusPerUnit;

  /// Bônus máximo (ex.: 1.0 = +100%). `null` = sem teto.
  final double? cap;

  double bonusFor(int sourceUnits) {
    final raw = bonusPerUnit * sourceUnits;
    final c = cap;
    return c == null ? raw : (raw < c ? raw : c);
  }
}

// ---------------------------------------------------------------------------
// Eventos aleatórios
// ---------------------------------------------------------------------------

sealed class EventEffect {
  const EventEffect();
}

/// Multiplica o alvo por [factor] durante [duration].
class TimedMultiplierEffect extends EventEffect {
  const TimedMultiplierEffect(this.target, this.factor, this.duration);
  final EffectTarget target;
  final double factor;
  final Duration duration;
}

/// Ganho instantâneo = min(fração do saldo, segundos de produção).
class InstantCashEffect extends EventEffect {
  const InstantCashEffect({
    required this.fractionOfBalance,
    required this.secondsOfProduction,
  });
  final double fractionOfBalance;
  final double secondsOfProduction;
}

class EventDef {
  const EventDef({
    required this.id,
    required this.titleTemplate,
    required this.description,
    required this.weight,
    required this.tapWindow,
    required this.onTap,
    this.onIgnore,
  });

  final String id;

  /// `{nnn}` é trocado por um número de 001 a 128 (só sabor).
  final String titleTemplate;
  final String description;

  /// Peso relativo no sorteio do tipo de evento.
  final int weight;
  final Duration tapWindow;
  final EventEffect onTap;

  /// Vazio no MVP: ignorar só faz perder o bônus.
  final EventEffect? onIgnore;
}

// ---------------------------------------------------------------------------
// Conquistas
// ---------------------------------------------------------------------------

sealed class AchievementCondition {
  const AchievementCondition();
}

class OwnGeneratorCondition extends AchievementCondition {
  const OwnGeneratorCondition(this.generatorId, this.quantity);
  final String generatorId;
  final int quantity;
}

class TotalClicksCondition extends AchievementCondition {
  const TotalClicksCondition(this.clicks);
  final int clicks;
}

class LifetimeEarningsCondition extends AchievementCondition {
  const LifetimeEarningsCondition(this.amount);
  final Money amount;
}

class EventsResolvedCondition extends AchievementCondition {
  const EventsResolvedCondition(this.count);
  final int count;
}

class PrestigeCountCondition extends AchievementCondition {
  const PrestigeCountCondition(this.count);
  final int count;
}

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.name,
    required this.description,
    required this.condition,
  });
  final String id;
  final String name;
  final String description;
  final AchievementCondition condition;
}
