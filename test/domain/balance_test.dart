import 'package:fibra_tycoon/domain/economy.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Critérios de balanceamento definidos na Fase 0.
void main() {
  final gens = standard.generators;

  test('são 20 geradores, em ordem crescente de custo', () {
    expect(gens.length, 20);
    for (var i = 1; i < gens.length; i++) {
      expect(gens[i].baseCost > gens[i - 1].baseCost, isTrue);
    }
  });

  test('custo entre 8x e 12x o anterior', () {
    for (var i = 1; i < gens.length; i++) {
      final r = gens[i].baseCost.ratio(gens[i - 1].baseCost);
      expect(r, inInclusiveRange(8, 12), reason: gens[i].id);
    }
  });

  test('produção entre 5x e 9x o anterior (desvio aceito na Fase 0)', () {
    for (var i = 1; i < gens.length; i++) {
      final r = gens[i].baseProduction.ratio(gens[i - 1].baseProduction);
      expect(r, inInclusiveRange(5, 9), reason: gens[i].id);
    }
  });

  test('payback cresce suave: entre 1,05x e 1,5x por degrau (sem parede)', () {
    for (var i = 1; i < gens.length; i++) {
      final r = gens[i].basePaybackSeconds / gens[i - 1].basePaybackSeconds;
      expect(r, inInclusiveRange(1.05, 1.5),
          reason: '${gens[i].id}: payback ${gens[i].basePaybackSeconds} s');
    }
  });

  test('primeiro payback é curto e o último cabe em 4 h', () {
    expect(gens.first.basePaybackSeconds, lessThanOrEqualTo(180));
    expect(gens.last.basePaybackSeconds, lessThanOrEqualTo(4 * 3600));
  });

  test('cada camada abre exigindo 5 do último gerador da anterior', () {
    for (var i = 1; i < gens.length; i++) {
      final req = gens[i].unlockRequirement!;
      expect(req.generatorId, gens[i - 1].id);
      final newLayer = gens[i].layer != gens[i - 1].layer;
      expect(req.quantity, newLayer ? 5 : 1, reason: gens[i].id);
    }
  });

  test('upgrades de patamar: 4 por gerador, custo >= 10x a base', () {
    for (final g in gens) {
      final tiers = standard.upgrades.where((u) => u.id.startsWith('tier_${g.id}_'));
      expect(tiers.length, 4, reason: g.id);
      for (final t in tiers) {
        expect(t.cost.ratio(g.baseCost), greaterThanOrEqualTo(10));
      }
    }
  });

  test('upgrade temático/sinergia nunca custa menos que 1 unidade do que exige', () {
    for (final u in standard.upgrades) {
      final req = u.requirement;
      if (req == null) continue;
      final g = gen(req.generatorId);
      expect(u.cost >= g.baseCost, isTrue, reason: u.id);
    }
  });

  test('produção com tudo comprado continua finita (double não estoura)', () {
    final s = GameState(
      owned: {for (final g in gens) g.id: 500},
      purchasedUpgrades: {for (final u in standard.upgrades) u.id},
      shares: 100000,
    );
    final total = totalProduction(s, standard).value;
    expect(total.isFinite, isTrue);
    expect(total, lessThan(1e100));
  });
}
