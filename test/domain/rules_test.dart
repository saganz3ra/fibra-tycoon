import 'dart:math' as math;

import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/catalog.dart';
import 'package:fibra_tycoon/domain/definitions/events.dart' as ev;
import 'package:fibra_tycoon/domain/economy.dart';
import 'package:fibra_tycoon/domain/game_rules.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Catálogo com um único evento, para testes determinísticos.
GameCatalog catalogWithOnlyEvent(String eventId) => GameCatalog(
      generators: standard.generators,
      upgrades: standard.upgrades,
      synergies: standard.synergies,
      events: ev.events.where((e) => e.id == eventId).toList(),
      achievements: standard.achievements,
    );

void main() {
  final rules = GameRules(standard);

  group('clique', () {
    test('aplica a economia na hora e conta o clique', () {
      final r = rules.click(GameState());
      expect(r.gained.value, 1);
      expect(r.state.money.value, 1);
      expect(r.state.stats.totalClicks, 1);
      expect(r.state.achievements, contains('a_primeiro_clique'));
    });

    test('N cliques seguidos = N × valor (nenhum se perde)', () {
      var s = GameState(purchasedUpgrades: {'u01_fusionadora'});
      for (var i = 0; i < 250; i++) {
        s = rules.click(s).state;
      }
      expect(s.money.value, 500);
      expect(s.stats.totalClicks, 250);
    });
  });

  group('compra de geradores', () {
    test('sem saldo: null', () {
      expect(rules.buyGenerator(GameState(), 'tecnico', BuyAmount.one), isNull);
    });

    test('bloqueado: null mesmo com saldo', () {
      final s = GameState(money: const Money(1e9));
      expect(rules.buyGenerator(s, 'drop_cto', BuyAmount.one), isNull);
    });

    test('x10 debita o custo da PG', () {
      final s = GameState(money: const Money(1e6));
      final next = rules.buyGenerator(s, 'tecnico', BuyAmount.ten)!;
      expect(next.ownedOf('tecnico'), 10);
      final cost = bulkCost(gen('tecnico'), 0, 10).value;
      expect(next.money.value, closeTo(1e6 - cost, 1e-6));
    });

    test('exatamente o preço de 1 unidade compra', () {
      final s = GameState(money: const Money(15));
      final next = rules.buyGenerator(s, 'tecnico', BuyAmount.one)!;
      expect(next.money.value, 0);
    });

    test('máx compra tudo que o saldo paga', () {
      final s = GameState(money: const Money(1000));
      final q = rules.quote(gen('tecnico'), s, BuyAmount.max);
      final next = rules.buyGenerator(s, 'tecnico', BuyAmount.max)!;
      expect(next.ownedOf('tecnico'), q.count);
      expect(next.money.value, greaterThanOrEqualTo(0));
      expect(next.money < unitCost(gen('tecnico'), q.count), isTrue);
    });

    test('máx sem saldo mostra o preço de 1, não comprável', () {
      final q = rules.quote(gen('tecnico'), GameState(), BuyAmount.max);
      expect(q.count, 1);
      expect(q.affordable, isFalse);
      expect(q.cost.value, 15);
    });
  });

  group('upgrades', () {
    test('compra uma vez só', () {
      final s = GameState(money: const Money(1000));
      final once = rules.buyUpgrade(s, 'u01_fusionadora')!;
      expect(once.money.value, 900);
      expect(rules.buyUpgrade(once, 'u01_fusionadora'), isNull);
    });

    test('requisito não cumprido: indisponível', () {
      final s = GameState(money: const Money(1e9));
      expect(rules.buyUpgrade(s, 'u07_xgs'), isNull);
    });

    test('lista de disponíveis vem ordenada por custo', () {
      final s = GameState(owned: {'tecnico': 10, 'drop_cto': 1});
      final list = rules.availableUpgrades(s);
      for (var i = 1; i < list.length; i++) {
        expect(list[i].cost >= list[i - 1].cost, isTrue);
      }
    });
  });

  group('game loop por delta time', () {
    test('36.000 ticks de 0,1 s = 1 tick de 3.600 s (RNF06)', () {
      final base = GameState(
        owned: {'tecnico': 37, 'drop_cto': 12, 'splitter': 3},
        purchasedUpgrades: {'u04_escada_fibra'},
        secondsToNextEvent: 1e9, // sem eventos no meio
      );
      var many = base;
      final random = math.Random(1);
      for (var i = 0; i < 36000; i++) {
        many = rules.tick(many, 0.1, random);
      }
      final one = rules.tick(base, 3600, math.Random(1));
      expect(relativelyEqual(many.money.value, one.money.value, tolerance: 1e-9), isTrue,
          reason: '${many.money.value} vs ${one.money.value}');
    });

    test('delta zero ou negativo não muda nada', () {
      final s = GameState(owned: {'tecnico': 10});
      expect(identical(rules.tick(s, 0, math.Random(1)), s), isTrue);
      expect(identical(rules.tick(s, -5, math.Random(1)), s), isTrue);
    });

    test('efeitos temporários expiram', () {
      final e1 = standard.event('e1_los')!;
      var s = rules.applyEventEffect(GameState(secondsToNextEvent: 1e9), e1.id, e1.onTap);
      expect(s.activeEffects, hasLength(1));
      s = rules.tick(s, 29, math.Random(1));
      expect(s.activeEffects, hasLength(1));
      s = rules.tick(s, 2, math.Random(1));
      expect(s.activeEffects, isEmpty);
    });
  });

  group('eventos', () {
    final losRules = GameRules(catalogWithOnlyEvent('e1_los'));

    test('aparece quando a contagem zera', () {
      final s = GameState(secondsToNextEvent: 1);
      final next = losRules.tick(s, 1.5, math.Random(3));
      expect(next.pendingEvent, isNotNull);
      expect(next.pendingEvent!.eventId, 'e1_los');
      expect(next.pendingEvent!.title, matches(RegExp(r'^LOS na CTO-\d{3}!$')));
      expect(next.secondsToNextEvent, inInclusiveRange(180, 480));
    });

    test('resolver dá o bônus ×7 e conta o chamado', () {
      final s = losRules.spawnEvent(GameState(owned: {'tecnico': 10}), math.Random(3));
      final resolved = losRules.resolveEvent(s);
      expect(resolved.pendingEvent, isNull);
      expect(resolved.stats.eventsResolved, 1);
      expect(totalProduction(resolved, standard).value, closeTo(7, 1e-9));
    });

    test('ignorar: alerta some, sem penalidade', () {
      final s = losRules.spawnEvent(
          GameState(owned: {'tecnico': 10}), math.Random(3));
      final expired = losRules.tick(s, 9, math.Random(3));
      expect(expired.pendingEvent, isNull);
      expect(expired.activeEffects, isEmpty);
      expect(expired.money.value, closeTo(9, 1e-9)); // só a produção normal
    });

    test('mesmo efeito não empilha: renova a duração', () {
      final e1 = standard.event('e1_los')!;
      var s = rules.applyEventEffect(GameState(), e1.id, e1.onTap);
      s = rules.tick(s.copyWith(secondsToNextEvent: 1e9), 20, math.Random(1));
      s = rules.applyEventEffect(s, e1.id, e1.onTap);
      expect(s.activeEffects, hasLength(1));
      expect(s.activeEffects.single.remainingSeconds, 30);
    });

    test('pico de tráfego: min(15% do saldo, 900 × R\$/s)', () {
      final e3 = standard.event('e3_pico')!;
      final s = GameState(money: const Money(1000), owned: {'tecnico': 10}); // 1/s
      final next = rules.applyEventEffect(s, e3.id, e3.onTap);
      expect(next.money.value, closeTo(1150, 1e-9));
      final poor = GameState(money: const Money(1e6), owned: {'tecnico': 10});
      expect(rules.applyEventEffect(poor, e3.id, e3.onTap).money.value,
          closeTo(1e6 + 900, 1e-6));
    });

    test('sorteio respeita os pesos (±3 p.p.)', () {
      final random = math.Random(42);
      final counts = <String, int>{};
      const n = 20000;
      for (var i = 0; i < n; i++) {
        final id = rules.pickEvent(random).id;
        counts[id] = (counts[id] ?? 0) + 1;
      }
      final totalWeight = standard.events.fold<int>(0, (a, e) => a + e.weight);
      for (final e in standard.events) {
        final expected = e.weight / totalWeight;
        final actual = (counts[e.id] ?? 0) / n;
        expect((actual - expected).abs(), lessThan(0.03), reason: e.id);
      }
    });
  });

  group('conquistas', () {
    test('desbloqueia por gerador e devolve o mesmo objeto se nada mudou', () {
      final s = GameState(owned: {'olt': 1});
      final once = rules.unlockAchievements(s);
      expect(once.achievements, contains('a_primeira_olt'));
      expect(identical(rules.unlockAchievements(once), once), isTrue);
    });
  });
}
