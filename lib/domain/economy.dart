import 'dart:math' as math;

import 'big_number.dart';
import 'definitions/catalog.dart';
import 'definitions/models.dart';
import 'game_state.dart';

/// Fórmulas do jogo. Tudo aqui é função pura: mesmo estado de entrada,
/// mesmo resultado, sem relógio, sem aleatoriedade, sem I/O.

const double costGrowth = 1.15;

/// Clique base, antes de upgrades.
const Money baseClickValue = Money(1.0);

/// Bônus de produção por Ação (+2%).
const double bonusPerShare = 0.02;

/// Divisor da fórmula de prestígio (1 T).
const double prestigeUnit = 1e12;

/// Teto do progresso offline.
const Duration maxOfflineDuration = Duration(hours: 8);

// ---------------------------------------------------------------------------
// Custos
// ---------------------------------------------------------------------------

/// Custo da próxima unidade com [owned] unidades: b · 1,15^n.
Money unitCost(GeneratorDef g, int owned) =>
    g.baseCost * math.pow(costGrowth, owned);

/// Custo de [count] unidades a partir de [owned] (soma de PG):
/// b · 1,15^n · (1,15^k − 1) / 0,15.
Money bulkCost(GeneratorDef g, int owned, int count) {
  if (count <= 0) return Money.zero;
  // (1,15¹ − 1) / 0,15 dá 1,0000000000000002 em double: sem este atalho, quem
  // tem exatamente o preço de 1 unidade não conseguiria comprar.
  if (count == 1) return unitCost(g, owned);
  final growth = (math.pow(costGrowth, count) - 1) / (costGrowth - 1);
  return unitCost(g, owned) * growth;
}

/// Quantas unidades cabem em [budget] (inversa da soma de PG).
///
/// O `floor` de um log em ponto flutuante pode errar por 1 para cima perto
/// do limite, então conferimos e corrigimos. Também nunca devolvemos algo
/// que não dê para pagar.
int maxAffordable(GeneratorDef g, int owned, Money budget) {
  final first = unitCost(g, owned);
  if (budget < first) return 0;
  final x = budget.value * (costGrowth - 1) / first.value + 1;
  var k = (math.log(x) / math.log(costGrowth)).floor();
  while (k > 0 && bulkCost(g, owned, k) > budget) {
    k--;
  }
  while (bulkCost(g, owned, k + 1) <= budget) {
    k++;
  }
  return k;
}

// ---------------------------------------------------------------------------
// Produção: pipeline de modificadores
// ---------------------------------------------------------------------------

/// Um estágio do cálculo de produção. A produção de um gerador é
/// base × unidades × (produto dos fatores de todos os estágios).
///
/// Por que um pipeline: a mecânica futura de gargalo de capacidade vira só
/// mais um estágio, sem `if` especial na fórmula (decisão D11).
abstract interface class ProductionModifier {
  double factorFor(GeneratorDef g, GameState state, GameCatalog catalog);
}

/// Upgrades `MultiplyEffect` comprados (gerador, camada ou global).
class UpgradeModifier implements ProductionModifier {
  const UpgradeModifier();
  @override
  double factorFor(GeneratorDef g, GameState state, GameCatalog catalog) {
    var factor = 1.0;
    for (final id in state.purchasedUpgrades) {
      final effect = catalog.upgrade(id)?.effect;
      if (effect is MultiplyEffect && effect.target.appliesToGenerator(g)) {
        factor *= effect.factor;
      }
    }
    return factor;
  }
}

/// Sinergias ativas: (1 + Σ bônus do gerador/camada) × (1 + Σ bônus global).
/// Somadas dentro de cada grupo para não virarem exponenciais por acidente.
class SynergyModifier implements ProductionModifier {
  const SynergyModifier();
  @override
  double factorFor(GeneratorDef g, GameState state, GameCatalog catalog) {
    var specific = 0.0;
    var global = 0.0;
    for (final synergy in activeSynergies(state, catalog)) {
      final bonus = synergy.bonusFor(state.ownedOf(synergy.sourceId));
      switch (synergy.target) {
        case GlobalTarget():
          global += bonus;
        case GeneratorTarget() || LayerTarget():
          if (synergy.target.appliesToGenerator(g)) specific += bonus;
        case ClickTarget():
          break;
      }
    }
    return (1 + specific) * (1 + global);
  }
}

/// +2% por Ação, aditivo.
class PrestigeModifier implements ProductionModifier {
  const PrestigeModifier();
  @override
  double factorFor(GeneratorDef g, GameState state, GameCatalog catalog) =>
      prestigeMultiplier(state.shares);
}

/// Multiplicadores temporários de eventos resolvidos.
class EventModifier implements ProductionModifier {
  const EventModifier();
  @override
  double factorFor(GeneratorDef g, GameState state, GameCatalog catalog) {
    var factor = 1.0;
    for (final active in state.activeEffects) {
      if (active.effect.target.appliesToGenerator(g)) {
        factor *= active.effect.factor;
      }
    }
    return factor;
  }
}

const List<ProductionModifier> defaultPipeline = [
  UpgradeModifier(),
  SynergyModifier(),
  PrestigeModifier(),
  EventModifier(),
];

/// Pipeline sem eventos: usado no progresso offline, onde eventos não existem.
const List<ProductionModifier> offlinePipeline = [
  UpgradeModifier(),
  SynergyModifier(),
  PrestigeModifier(),
];

double prestigeMultiplier(int shares) => 1 + bonusPerShare * shares;

Iterable<Synergy> activeSynergies(GameState state, GameCatalog catalog) sync* {
  for (final id in state.purchasedUpgrades) {
    final effect = catalog.upgrade(id)?.effect;
    if (effect is ActivateSynergyEffect) {
      final synergy = catalog.synergy(effect.synergyId);
      if (synergy != null) yield synergy;
    }
  }
}

/// Multiplicador total aplicado a UMA unidade do gerador.
double multiplierFor(
  GeneratorDef g,
  GameState state,
  GameCatalog catalog, {
  List<ProductionModifier> pipeline = defaultPipeline,
}) {
  var factor = 1.0;
  for (final stage in pipeline) {
    factor *= stage.factorFor(g, state, catalog);
  }
  return factor;
}

/// R$/s de todas as unidades do gerador [g].
Money productionOf(
  GeneratorDef g,
  GameState state,
  GameCatalog catalog, {
  List<ProductionModifier> pipeline = defaultPipeline,
}) {
  final units = state.ownedOf(g.id);
  if (units == 0) return Money.zero;
  return g.baseProduction *
      (units * multiplierFor(g, state, catalog, pipeline: pipeline));
}

/// R$/s total.
Money totalProduction(
  GameState state,
  GameCatalog catalog, {
  List<ProductionModifier> pipeline = defaultPipeline,
}) {
  var total = Money.zero;
  for (final g in catalog.generators) {
    total += productionOf(g, state, catalog, pipeline: pipeline);
  }
  return total;
}

// ---------------------------------------------------------------------------
// Clique
// ---------------------------------------------------------------------------

/// Valor de um clique:
/// (base × upgrades de clique × (1 + sinergias de clique) + fração × R$/s)
/// × multiplicadores de evento no clique.
Money clickValue(GameState state, GameCatalog catalog) {
  var multiplier = 1.0;
  var fromProduction = 0.0;
  for (final id in state.purchasedUpgrades) {
    final effect = catalog.upgrade(id)?.effect;
    switch (effect) {
      case MultiplyEffect(target: ClickTarget(), :final factor):
        multiplier *= factor;
      case ClickFromProductionEffect(:final fraction):
        fromProduction += fraction;
      default:
        break;
    }
  }

  var synergyBonus = 0.0;
  for (final synergy in activeSynergies(state, catalog)) {
    if (synergy.target is ClickTarget) {
      synergyBonus += synergy.bonusFor(state.ownedOf(synergy.sourceId));
    }
  }

  var value = baseClickValue * (multiplier * (1 + synergyBonus));
  if (fromProduction > 0) {
    value += totalProduction(state, catalog) * fromProduction;
  }

  for (final active in state.activeEffects) {
    if (active.effect.target is ClickTarget) {
      value *= active.effect.factor;
    }
  }
  return value;
}

// ---------------------------------------------------------------------------
// Desbloqueios
// ---------------------------------------------------------------------------

bool isGeneratorUnlocked(GeneratorDef g, GameState state) {
  if (state.ownedOf(g.id) > 0) return true;
  final req = g.unlockRequirement;
  return req == null || state.ownedOf(req.generatorId) >= req.quantity;
}

bool isUpgradeAvailable(UpgradeDef u, GameState state) {
  if (state.hasUpgrade(u.id)) return false;
  final req = u.requirement;
  return req == null || state.ownedOf(req.generatorId) >= req.quantity;
}

// ---------------------------------------------------------------------------
// Prestígio
// ---------------------------------------------------------------------------

/// Ações totais que a vida inteira de ganhos vale: ⌊∛(ganho / 1 T)⌋.
int totalSharesFor(Money lifetimeEarnings) {
  if (!lifetimeEarnings.isPositive) return 0;
  final raw = math.pow(lifetimeEarnings.value / prestigeUnit, 1 / 3).toDouble();
  // Corrige erro de ponto flutuante em cubos exatos (ex.: ∛8 = 1,9999...).
  // Em double para não estourar int com valores enormes.
  var shares = raw.floor();
  final next = (shares + 1).toDouble();
  if (next * next * next * prestigeUnit <= lifetimeEarnings.value) {
    shares++;
  } else {
    final current = shares.toDouble();
    if (shares > 0 && current * current * current * prestigeUnit > lifetimeEarnings.value) {
      shares--;
    }
  }
  return shares;
}

/// Ganho total na vida necessário para valer [shares] Ações: n³ × 1 T.
Money earningsForShares(int shares) {
  final n = shares.toDouble();
  return Money(n * n * n * prestigeUnit);
}

/// Ações que a próxima venda daria.
int sharesToGain(GameState state) =>
    math.max(0, totalSharesFor(state.lifetimeEarnings) - state.shares);

// ---------------------------------------------------------------------------
// Progresso offline
// ---------------------------------------------------------------------------

/// Tempo offline válido entre [lastSeenUtc] e [nowUtc].
///
/// Relógio voltado para trás (delta negativo) conta como zero; acima do teto
/// conta como o teto. Assim alterar o relógio do aparelho nunca dá mais que
/// 8 h nem tira dinheiro do jogador.
Duration offlineElapsed(DateTime? lastSeenUtc, DateTime nowUtc) {
  if (lastSeenUtc == null) return Duration.zero;
  final delta = nowUtc.difference(lastSeenUtc);
  if (delta.isNegative) return Duration.zero;
  return delta > maxOfflineDuration ? maxOfflineDuration : delta;
}

/// Ganho offline: produção sem eventos × segundos.
Money offlineEarnings(GameState state, GameCatalog catalog, Duration elapsed) {
  final seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
  return totalProduction(state, catalog, pipeline: offlinePipeline) * seconds;
}
