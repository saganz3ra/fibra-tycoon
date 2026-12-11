import 'dart:math' as math;

import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/economy.dart';
import 'package:fibra_tycoon/domain/game_rules.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  final rules = GameRules(standard);

  group('totalSharesFor = ⌊∛(ganho / 1 T)⌋', () {
    final cases = <double, int>{
      0: 0,
      9.99e11: 0,
      1e12: 1,
      7.99e12: 1,
      8e12: 2, // cubo exato: não pode virar 1 por erro de ponto flutuante
      2.7e13: 3,
      1e15: 10,
      1e18: 100,
      1e21: 1000,
    };
    cases.forEach((earnings, shares) {
      test('$earnings -> $shares', () {
        expect(totalSharesFor(Money(earnings)), shares);
      });
    });

    test('cubos exatos de 1 a 2000', () {
      for (var n = 1; n <= 2000; n++) {
        final earnings = Money(n.toDouble() * n * n * 1e12);
        expect(totalSharesFor(earnings), n, reason: 'n=$n');
      }
    });

    test('valores astronômicos não estouram int', () {
      expect(totalSharesFor(const Money(1e40)), greaterThan(0));
    });
  });

  test('sharesToGain desconta as Ações já recebidas', () {
    final s = GameState(lifetimeEarnings: const Money(1e15), shares: 4);
    expect(sharesToGain(s), 6);
  });

  test('multiplicador de prestígio é aditivo: 1 + 0,02 × A', () {
    expect(prestigeMultiplier(0), 1);
    expect(prestigeMultiplier(50), closeTo(2.0, 1e-12));
  });

  group('vender o provedor', () {
    final rich = GameState(
      money: const Money(5e14),
      runEarnings: const Money(1e15),
      lifetimeEarnings: const Money(1e15),
      owned: {'tecnico': 50, 'olt': 20},
      purchasedUpgrades: {'u01_fusionadora'},
      achievements: {'a_primeiro_clique'},
      settings: const GameSettings(soundEnabled: false),
    );

    test('reinicia a run e preserva o que é permanente', () {
      final next = rules.prestige(rich, math.Random(1))!;
      expect(next.shares, 10);
      expect(next.money, Money.zero);
      expect(next.runEarnings, Money.zero);
      expect(next.owned, isEmpty);
      expect(next.purchasedUpgrades, isEmpty);
      expect(next.lifetimeEarnings.value, 1e15);
      expect(next.achievements, contains('a_primeiro_clique'));
      expect(next.achievements, contains('a_primeira_venda'));
      expect(next.settings.soundEnabled, isFalse);
      expect(next.stats.prestigeCount, 1);
    });

    test('sem Ação nova, não dá para vender', () {
      final poor = GameState(lifetimeEarnings: const Money(5e11));
      expect(rules.prestige(poor, math.Random(1)), isNull);
    });

    test('vender de novo logo em seguida não rende nada (anti-abuso)', () {
      final once = rules.prestige(rich, math.Random(1))!;
      expect(rules.prestige(once, math.Random(1)), isNull);
    });
  });
}
