import 'dart:math' as math;

import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/catalog.dart';
import 'package:fibra_tycoon/domain/definitions/events.dart' as ev;
import 'package:fibra_tycoon/domain/definitions/models.dart';
import 'package:fibra_tycoon/domain/economy.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  group('custo', () {
    test('custo unitário = base × 1,15^n', () {
      final g = gen('tecnico');
      expect(unitCost(g, 0).value, 15);
      expect(unitCost(g, 1).value, closeTo(17.25, 1e-9));
      expect(unitCost(g, 10).value, closeTo(15 * math.pow(1.15, 10), 1e-9));
    });

    test('custo em lote (PG) = soma dos custos unitários', () {
      for (final id in ['tecnico', 'olt', 'satelites']) {
        final g = gen(id);
        for (final n in [0, 1, 7, 42, 150]) {
          for (final k in [1, 10, 100]) {
            var sum = 0.0;
            for (var i = 0; i < k; i++) {
              sum += unitCost(g, n + i).value;
            }
            expect(relativelyEqual(bulkCost(g, n, k).value, sum, tolerance: 1e-9),
                isTrue,
                reason: '$id n=$n k=$k');
          }
        }
      }
    });

    test('lote de 0 custa 0', () {
      expect(bulkCost(gen('tecnico'), 5, 0), Money.zero);
    });

    test('máximo comprável é exato nas bordas', () {
      for (final id in ['tecnico', 'bng', 'satelites']) {
        final g = gen(id);
        for (final n in [0, 3, 50]) {
          for (var k = 1; k <= 120; k += 7) {
            final exact = bulkCost(g, n, k);
            expect(maxAffordable(g, n, exact), k, reason: '$id n=$n k=$k exato');
            final justBelow = Money(exact.value * (1 - 1e-12));
            expect(maxAffordable(g, n, justBelow), k - 1,
                reason: '$id n=$n k=$k abaixo');
          }
        }
      }
    });

    test('sem saldo para 1 unidade, máximo é 0', () {
      expect(maxAffordable(gen('tecnico'), 0, const Money(14.99)), 0);
    });
  });

  group('produção', () {
    test('base × unidades', () {
      final s = stateWith(owned: {'tecnico': 10});
      expect(productionOf(gen('tecnico'), s, standard).value, closeTo(1.0, 1e-12));
    });

    test('upgrades de gerador multiplicam', () {
      final s = stateWith(
        owned: {'tecnico': 10},
        upgrades: {'u04_escada_fibra', 'tier_tecnico_i'},
      );
      expect(productionOf(gen('tecnico'), s, standard).value, closeTo(4.0, 1e-12));
    });

    test('upgrade de camada só afeta a camada', () {
      final s = stateWith(
        owned: {'switch_l2': 1, 'olt': 1},
        upgrades: {'u10_mpls'},
      );
      expect(productionOf(gen('switch_l2'), s, standard).value, closeTo(3e4 * 1.5, 1e-6));
      expect(productionOf(gen('olt'), s, standard).value, closeTo(60, 1e-9));
    });

    test('prestígio: +2% por Ação', () {
      final s = stateWith(owned: {'tecnico': 10}, shares: 10);
      expect(productionOf(gen('tecnico'), s, standard).value, closeTo(1.2, 1e-12));
    });

    test('sinergia S1: +2% nas OLTs por Switch L3', () {
      final s = stateWith(
        owned: {'olt': 1, 'switch_l3': 10},
        upgrades: {'s1_uplink'},
      );
      expect(productionOf(gen('olt'), s, standard).value, closeTo(60 * 1.2, 1e-9));
    });

    test('sinergia desligada não conta', () {
      final s = stateWith(owned: {'olt': 1, 'switch_l3': 10});
      expect(productionOf(gen('olt'), s, standard).value, closeTo(60, 1e-9));
    });

    test('sinergia S2 respeita o teto de +50%', () {
      final s = stateWith(
        owned: {'tecnico': 1, 'dns': 100},
        upgrades: {'s2_resolver'},
      );
      expect(productionOf(gen('tecnico'), s, standard).value, closeTo(0.1 * 1.5, 1e-12));
    });

    test('sinergia S3 dobra o backbone com 10+ caches', () {
      final s = stateWith(
        owned: {'transito': 1, 'cache_cdn': 15},
        upgrades: {'s3_borda'},
      );
      expect(productionOf(gen('transito'), s, standard).value, closeTo(4e12 * 2, 1));
    });

    test('sinergias no mesmo alvo se SOMAM (não multiplicam)', () {
      final catalog = GameCatalog(
        generators: const [
          GeneratorDef(id: 'a', name: 'A', description: '', layer: Layer.campo,
              baseCost: Money(1), baseProduction: Money(1)),
          GeneratorDef(id: 'b', name: 'B', description: '', layer: Layer.campo,
              baseCost: Money(1), baseProduction: Money(1)),
          GeneratorDef(id: 'c', name: 'C', description: '', layer: Layer.campo,
              baseCost: Money(1), baseProduction: Money(1)),
        ],
        upgrades: const [
          UpgradeDef(id: 'sb', name: '', description: '', cost: Money(1),
              effect: ActivateSynergyEffect('b_a'), kind: UpgradeKind.synergy),
          UpgradeDef(id: 'sc', name: '', description: '', cost: Money(1),
              effect: ActivateSynergyEffect('c_a'), kind: UpgradeKind.synergy),
        ],
        synergies: const [
          Synergy(id: 'b_a', name: '', sourceId: 'b',
              target: GeneratorTarget('a'), bonusPerUnit: 0.1),
          Synergy(id: 'c_a', name: '', sourceId: 'c',
              target: GeneratorTarget('a'), bonusPerUnit: 0.1),
        ],
        events: const [],
        achievements: const [],
      );
      final s = stateWith(owned: {'a': 1, 'b': 1, 'c': 1}, upgrades: {'sb', 'sc'});
      expect(productionOf(catalog.generator('a')!, s, catalog).value, closeTo(1.2, 1e-12));
    });

    test('evento ativo multiplica a produção; pipeline offline ignora', () {
      final e1 = ev.events.firstWhere((e) => e.id == 'e1_los');
      final s = stateWith(
        owned: {'tecnico': 10},
        effects: [
          ActiveEffect(
            eventId: e1.id,
            effect: e1.onTap as TimedMultiplierEffect,
            remainingSeconds: 10,
          ),
        ],
      );
      expect(totalProduction(s, standard).value, closeTo(7.0, 1e-12));
      expect(totalProduction(s, standard, pipeline: offlinePipeline).value,
          closeTo(1.0, 1e-12));
    });
  });

  group('clique', () {
    test('base é 1', () {
      expect(clickValue(stateWith(), standard).value, 1);
    });

    test('upgrades de clique multiplicam', () {
      final s = stateWith(upgrades: {'u01_fusionadora', 'u02_clivador'});
      expect(clickValue(s, standard).value, 4);
    });

    test('Laudo de OTDR soma 1% do R\$/s', () {
      final s = stateWith(
        owned: {'olt': 10}, // 600 R$/s
        upgrades: {'u01_fusionadora', 'u03_otdr'},
      );
      expect(clickValue(s, standard).value, closeTo(2 + 6, 1e-9));
    });

    test('evento de clique (E2) multiplica', () {
      final e2 = ev.events.firstWhere((e) => e.id == 'e2_escalado');
      final s = stateWith(effects: [
        ActiveEffect(
          eventId: e2.id,
          effect: e2.onTap as TimedMultiplierEffect,
          remainingSeconds: 5,
        ),
      ]);
      expect(clickValue(s, standard).value, 20);
    });
  });

  group('desbloqueio', () {
    test('primeiro gerador livre; próximo exige o anterior', () {
      final empty = GameState();
      expect(isGeneratorUnlocked(gen('tecnico'), empty), isTrue);
      expect(isGeneratorUnlocked(gen('drop_cto'), empty), isFalse);
      expect(isGeneratorUnlocked(gen('drop_cto'), stateWith(owned: {'tecnico': 1})), isTrue);
    });

    test('nova camada exige 5 do último gerador da anterior', () {
      expect(isGeneratorUnlocked(gen('olt'), stateWith(owned: {'splitter': 4})), isFalse);
      expect(isGeneratorUnlocked(gen('olt'), stateWith(owned: {'splitter': 5})), isTrue);
    });
  });
}
