import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/catalog.dart';
import 'package:fibra_tycoon/domain/definitions/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catálogo padrão é válido e tem o conteúdo da Fase 0', () {
    final c = GameCatalog.standard();
    expect(c.generators, hasLength(20));
    expect(c.upgrades.where((u) => u.kind == UpgradeKind.thematic), hasLength(15));
    expect(c.upgrades.where((u) => u.kind == UpgradeKind.synergy), hasLength(6));
    expect(c.upgrades.where((u) => u.kind == UpgradeKind.tier), hasLength(80));
    expect(c.synergies, hasLength(6));
    expect(c.events, hasLength(4));
    expect(c.achievements, isNotEmpty);
  });

  test('referência para gerador inexistente falha ao montar o catálogo', () {
    expect(
      () => GameCatalog(
        generators: const [],
        upgrades: const [
          UpgradeDef(
            id: 'x',
            name: 'x',
            description: '',
            cost: Money(1),
            effect: MultiplyEffect(GeneratorTarget('nao_existe'), 2),
            kind: UpgradeKind.thematic,
          ),
        ],
        synergies: const [],
        events: const [],
        achievements: const [],
      ),
      throwsStateError,
    );
  });

  test('nenhum nome de marca real no conteúdo (RNF14)', () {
    const forbidden = [
      'huawei', 'datacom', 'furukawa', 'mikrotik', 'cisco', 'juniper',
      'nokia', 'zte', 'fiberhome', 'intelbras', 'starlink',
    ];
    final c = GameCatalog.standard();
    final texts = [
      for (final g in c.generators) ...[g.name, g.description],
      for (final u in c.upgrades) ...[u.name, u.description],
      for (final e in c.events) ...[e.titleTemplate, e.description],
      for (final a in c.achievements) ...[a.name, a.description],
    ].map((t) => t.toLowerCase());
    for (final t in texts) {
      for (final brand in forbidden) {
        expect(t.contains(brand), isFalse, reason: '"$t" cita $brand');
      }
    }
  });
}
