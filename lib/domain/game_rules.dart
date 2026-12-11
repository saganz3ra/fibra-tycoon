import 'dart:math' as math;

import 'big_number.dart';
import 'definitions/catalog.dart';
import 'definitions/events.dart';
import 'definitions/models.dart';
import 'economy.dart';
import 'game_state.dart';

/// Tamanho do lote de compra.
enum BuyAmount {
  one('x1', 1),
  ten('x10', 10),
  hundred('x100', 100),
  max('máx', null);

  const BuyAmount(this.label, this.fixedCount);
  final String label;

  /// `null` = máximo que o saldo paga.
  final int? fixedCount;
}

/// Preço de um lote: quantas unidades e quanto custa.
class PurchaseQuote {
  const PurchaseQuote(this.count, this.cost, {required this.affordable});
  final int count;
  final Money cost;
  final bool affordable;
}

class ClickResult {
  const ClickResult(this.state, this.gained);
  final GameState state;
  final Money gained;
}

class OfflineResult {
  const OfflineResult(this.state, this.gained, this.elapsed);
  final GameState state;
  final Money gained;
  final Duration elapsed;
}

/// Transições de estado do jogo. Puras: recebem um estado e devolvem outro.
///
/// O controller (camada application) só decide QUANDO chamar cada regra
/// (timer, toque, lifecycle); o QUE acontece mora aqui e é 100% testável.
class GameRules {
  GameRules(this.catalog);

  final GameCatalog catalog;

  // -------------------------------------------------------------------------
  // Início
  // -------------------------------------------------------------------------

  GameState newGame(math.Random random) =>
      GameState(secondsToNextEvent: nextEventDelay(random));

  double nextEventDelay(math.Random random) {
    final min = minEventInterval.inSeconds;
    final max = maxEventInterval.inSeconds;
    return (min + random.nextDouble() * (max - min)).toDouble();
  }

  // -------------------------------------------------------------------------
  // Dinheiro
  // -------------------------------------------------------------------------

  GameState addEarnings(GameState s, Money amount) {
    if (!amount.isPositive) return s;
    return s.copyWith(
      money: s.money + amount,
      runEarnings: s.runEarnings + amount,
      lifetimeEarnings: s.lifetimeEarnings + amount,
    );
  }

  // -------------------------------------------------------------------------
  // Clique
  // -------------------------------------------------------------------------

  /// A economia é aplicada na hora; animação é só feedback e não participa.
  ClickResult click(GameState s) {
    final gained = clickValue(s, catalog);
    final next = addEarnings(s, gained).copyWith(
      stats: s.stats.copyWith(totalClicks: s.stats.totalClicks + 1),
    );
    return ClickResult(unlockAchievements(next), gained);
  }

  // -------------------------------------------------------------------------
  // Compra de geradores
  // -------------------------------------------------------------------------

  PurchaseQuote quote(GeneratorDef g, GameState s, BuyAmount amount) {
    final owned = s.ownedOf(g.id);
    final fixed = amount.fixedCount;
    if (fixed != null) {
      final cost = bulkCost(g, owned, fixed);
      return PurchaseQuote(fixed, cost, affordable: cost <= s.money);
    }
    final max = maxAffordable(g, owned, s.money);
    if (max == 0) {
      // Mostra o preço de 1 para o jogador saber quanto falta.
      return PurchaseQuote(1, unitCost(g, owned), affordable: false);
    }
    return PurchaseQuote(max, bulkCost(g, owned, max), affordable: true);
  }

  /// `null` se a compra não for possível (bloqueado ou sem saldo).
  GameState? buyGenerator(GameState s, String generatorId, BuyAmount amount) {
    final g = catalog.generator(generatorId);
    if (g == null || !isGeneratorUnlocked(g, s)) return null;
    final q = quote(g, s, amount);
    if (!q.affordable || q.count <= 0) return null;
    final owned = Map<String, int>.of(s.owned)
      ..[g.id] = s.ownedOf(g.id) + q.count;
    return unlockAchievements(s.copyWith(money: s.money - q.cost, owned: owned));
  }

  // -------------------------------------------------------------------------
  // Upgrades
  // -------------------------------------------------------------------------

  List<UpgradeDef> availableUpgrades(GameState s) {
    final list = catalog.upgrades.where((u) => isUpgradeAvailable(u, s)).toList()
      ..sort((a, b) => a.cost.value.compareTo(b.cost.value));
    return list;
  }

  GameState? buyUpgrade(GameState s, String upgradeId) {
    final u = catalog.upgrade(upgradeId);
    if (u == null || !isUpgradeAvailable(u, s) || u.cost > s.money) return null;
    return s.copyWith(
      money: s.money - u.cost,
      purchasedUpgrades: {...s.purchasedUpgrades, u.id},
    );
  }

  // -------------------------------------------------------------------------
  // Tick (game loop por delta time)
  // -------------------------------------------------------------------------

  /// Avança o jogo em [dtSeconds] de tempo REAL decorrido.
  ///
  /// Nada aqui depende de quantos ticks já rodaram: 10 ticks de 0,1 s e
  /// 1 tick de 1 s chegam ao mesmo saldo (RNF06), a menos de eventos que
  /// expiram no meio do intervalo.
  GameState tick(GameState s, double dtSeconds, math.Random random) {
    if (dtSeconds <= 0) return s;

    var next = addEarnings(s, totalProduction(s, catalog) * dtSeconds);

    // Efeitos temporários.
    if (next.activeEffects.isNotEmpty) {
      final remaining = <ActiveEffect>[];
      for (final e in next.activeEffects) {
        final left = e.remainingSeconds - dtSeconds;
        if (left > 0) remaining.add(e.withRemaining(left));
      }
      next = next.copyWith(activeEffects: remaining);
    }

    // Evento pendente ou contagem para o próximo.
    final pending = next.pendingEvent;
    if (pending != null) {
      final left = pending.remainingSeconds - dtSeconds;
      if (left > 0) {
        next = next.copyWith(pendingEvent: pending.withRemaining(left));
      } else {
        next = _expireEvent(next, pending);
      }
    } else {
      final left = next.secondsToNextEvent - dtSeconds;
      next = left > 0
          ? next.copyWith(secondsToNextEvent: left)
          : spawnEvent(next, random);
    }

    return unlockAchievements(next);
  }

  // -------------------------------------------------------------------------
  // Eventos
  // -------------------------------------------------------------------------

  EventDef pickEvent(math.Random random) {
    final total = catalog.events.fold<int>(0, (sum, e) => sum + e.weight);
    var roll = random.nextInt(total);
    for (final e in catalog.events) {
      if (roll < e.weight) return e;
      roll -= e.weight;
    }
    return catalog.events.last; // inalcançável com pesos > 0
  }

  GameState spawnEvent(GameState s, math.Random random) {
    if (catalog.events.isEmpty) {
      return s.copyWith(secondsToNextEvent: nextEventDelay(random));
    }
    final def = pickEvent(random);
    final number = (random.nextInt(128) + 1).toString().padLeft(3, '0');
    final event = PendingEvent(
      eventId: def.id,
      title: def.titleTemplate.replaceAll('{nnn}', number),
      x: 0.15 + random.nextDouble() * 0.7,
      y: 0.15 + random.nextDouble() * 0.55,
      remainingSeconds: def.tapWindow.inMilliseconds / 1000,
    );
    return s.copyWith(pendingEvent: event, secondsToNextEvent: nextEventDelay(random));
  }

  /// Jogador tocou no alerta a tempo.
  GameState resolveEvent(GameState s) {
    final pending = s.pendingEvent;
    if (pending == null) return s;
    final def = catalog.event(pending.eventId);
    var next = s.copyWith(
      pendingEvent: null,
      stats: s.stats.copyWith(eventsResolved: s.stats.eventsResolved + 1),
    );
    if (def != null) next = applyEventEffect(next, def.id, def.onTap);
    return unlockAchievements(next);
  }

  GameState _expireEvent(GameState s, PendingEvent pending) {
    var next = s.copyWith(pendingEvent: null);
    final ignore = catalog.event(pending.eventId)?.onIgnore;
    if (ignore != null) next = applyEventEffect(next, pending.eventId, ignore);
    return next;
  }

  GameState applyEventEffect(GameState s, String eventId, EventEffect effect) {
    switch (effect) {
      case final TimedMultiplierEffect timed:
        // O mesmo efeito não empilha: tocar de novo renova a duração.
        final others = s.activeEffects.where((a) => a.eventId != eventId);
        return s.copyWith(activeEffects: [
          ...others,
          ActiveEffect(
            eventId: eventId,
            effect: timed,
            remainingSeconds: timed.duration.inMilliseconds / 1000,
          ),
        ]);
      case final InstantCashEffect cash:
        final fromBalance = s.money * cash.fractionOfBalance;
        final fromProduction =
            totalProduction(s, catalog) * cash.secondsOfProduction;
        return addEarnings(s, Money.min(fromBalance, fromProduction));
    }
  }

  // -------------------------------------------------------------------------
  // Prestígio
  // -------------------------------------------------------------------------

  /// Vende o provedor. `null` se ainda não renderia nenhuma Ação.
  GameState? prestige(GameState s, math.Random random) {
    final gain = sharesToGain(s);
    if (gain < 1) return null;
    final next = GameState(
      shares: s.shares + gain,
      lifetimeEarnings: s.lifetimeEarnings,
      stats: s.stats.copyWith(prestigeCount: s.stats.prestigeCount + 1),
      achievements: s.achievements,
      settings: s.settings,
      lastSeenUtc: s.lastSeenUtc,
      secondsToNextEvent: nextEventDelay(random),
    );
    return unlockAchievements(next);
  }

  // -------------------------------------------------------------------------
  // Offline
  // -------------------------------------------------------------------------

  /// Credita o tempo fora (com teto e sem tempo negativo) e limpa o que é
  /// só de sessão: efeitos de evento e alerta pendente.
  OfflineResult applyOffline(GameState s, DateTime nowUtc) {
    final elapsed = offlineElapsed(s.lastSeenUtc, nowUtc);
    final gained = offlineEarnings(s, catalog, elapsed);
    final next = addEarnings(s, gained).copyWith(
      activeEffects: const [],
      pendingEvent: null,
      lastSeenUtc: nowUtc,
    );
    return OfflineResult(unlockAchievements(next), gained, elapsed);
  }

  // -------------------------------------------------------------------------
  // Conquistas
  // -------------------------------------------------------------------------

  /// Devolve o MESMO objeto se nada novo foi desbloqueado, para não gerar
  /// notificações à toa.
  GameState unlockAchievements(GameState s) {
    Set<String>? unlocked;
    for (final a in catalog.achievements) {
      if (s.achievements.contains(a.id)) continue;
      if (_isMet(a.condition, s)) {
        (unlocked ??= {...s.achievements}).add(a.id);
      }
    }
    return unlocked == null ? s : s.copyWith(achievements: unlocked);
  }

  bool _isMet(AchievementCondition c, GameState s) => switch (c) {
        OwnGeneratorCondition(:final generatorId, :final quantity) =>
          s.ownedOf(generatorId) >= quantity,
        TotalClicksCondition(:final clicks) => s.stats.totalClicks >= clicks,
        LifetimeEarningsCondition(:final amount) => s.lifetimeEarnings >= amount,
        EventsResolvedCondition(:final count) => s.stats.eventsResolved >= count,
        PrestigeCountCondition(:final count) => s.stats.prestigeCount >= count,
      };
}
