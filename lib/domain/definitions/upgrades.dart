import '../big_number.dart';
import 'models.dart';

/// 15 upgrades temáticos (tabela da Fase 0).
const List<UpgradeDef> thematicUpgrades = [
  UpgradeDef(
    id: 'u01_fusionadora',
    name: 'Fusionadora melhor',
    description: 'Emendas mais rápidas. Clique ×2.',
    cost: Money(100),
    effect: MultiplyEffect(ClickTarget(), 2),
    kind: UpgradeKind.thematic,
  ),
  UpgradeDef(
    id: 'u02_clivador',
    name: 'Clivador de precisão',
    description: 'Corte perfeito, menos perda. Clique ×2.',
    cost: Money(1e4),
    effect: MultiplyEffect(ClickTarget(), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('tecnico', 10),
  ),
  UpgradeDef(
    id: 'u03_otdr',
    name: 'Laudo de OTDR',
    description: 'Cada clique rende também 1% do R\$/s.',
    cost: Money(1e6),
    effect: ClickFromProductionEffect(0.01),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('splitter', 10),
  ),
  UpgradeDef(
    id: 'u04_escada_fibra',
    name: 'Escada de fibra de vidro',
    description: 'Mais leve e isolada. Técnico ×2.',
    cost: Money(150),
    effect: MultiplyEffect(GeneratorTarget('tecnico'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('tecnico', 1),
  ),
  UpgradeDef(
    id: 'u05_conector',
    name: 'Conector pré-polido',
    description: 'Instalação sem fusão. Drop/CTO ×2.',
    cost: Money(1.5e3),
    effect: MultiplyEffect(GeneratorTarget('drop_cto'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('drop_cto', 1),
  ),
  UpgradeDef(
    id: 'u06_splitter_164',
    name: 'Splitter 1:16 → 1:64',
    description: 'Mais clientes por porta. Splitter ×2.',
    cost: Money(1.5e4),
    effect: MultiplyEffect(GeneratorTarget('splitter'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('splitter', 10),
  ),
  UpgradeDef(
    id: 'u07_xgs',
    name: 'GPON → XGS-PON',
    description: 'Quatro vezes a banda na mesma fibra. OLT ×2.',
    cost: Money(1.5e5),
    effect: MultiplyEffect(GeneratorTarget('olt'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('olt', 10),
  ),
  UpgradeDef(
    id: 'u08_sfp',
    name: 'Óptica SFP+',
    description: 'Uplinks de 10G nas placas. Placa GPON extra ×2.',
    cost: Money(1.5e6),
    effect: MultiplyEffect(GeneratorTarget('placa_gpon'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('placa_gpon', 10),
  ),
  UpgradeDef(
    id: 'u09_lacp',
    name: 'Agregação de links (LACP)',
    description: 'Vários links somados em um. Switch L2 ×2.',
    cost: Money(1.5e8),
    effect: MultiplyEffect(GeneratorTarget('switch_l2'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('switch_l2', 10),
  ),
  UpgradeDef(
    id: 'u10_mpls',
    name: 'MPLS no anel',
    description: 'Engenharia de tráfego. Camada Agregação ×1,5.',
    cost: Money(1.5e10),
    effect: MultiplyEffect(LayerTarget(Layer.agregacao), 1.5),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('anel', 5),
  ),
  UpgradeDef(
    id: 'u11_bng_redundante',
    name: 'BNG redundante',
    description: 'Failover sem queda de sessão. Camada Núcleo ×2.',
    cost: Money(1.5e12),
    effect: MultiplyEffect(LayerTarget(Layer.nucleo), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('bng', 10),
  ),
  UpgradeDef(
    id: 'u12_full_routing',
    name: 'Full routing BGP',
    description: 'Tabela completa da internet. Roteador de borda ×2.',
    cost: Money(1.5e12),
    effect: MultiplyEffect(GeneratorTarget('bgp'), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('bgp', 10),
  ),
  UpgradeDef(
    id: 'u13_anycast',
    name: 'DNS anycast',
    description: 'O servidor mais perto responde. Camada Serviços ×1,5.',
    cost: Money(1.5e14),
    effect: MultiplyEffect(LayerTarget(Layer.servicos), 1.5),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('dns', 10),
  ),
  UpgradeDef(
    id: 'u14_peering',
    name: 'Peering direto',
    description: 'Tráfego sem intermediário. Camada Backbone ×2.',
    cost: Money(1.5e18),
    effect: MultiplyEffect(LayerTarget(Layer.backbone), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('ix', 5),
  ),
  UpgradeDef(
    id: 'u15_repetidores',
    name: 'Repetidores ópticos',
    description: 'Sinal forte a milhares de km. Camada Endgame ×2.',
    cost: Money(1.5e20),
    effect: MultiplyEffect(LayerTarget(Layer.endgame), 2),
    kind: UpgradeKind.thematic,
    requirement: OwnsGenerator('submarino', 5),
  ),
];

/// Upgrades que ativam sinergias. Custo ~10x o baseCost da fonte, para a
/// sinergia chegar quando a fonte já é relevante.
const List<UpgradeDef> synergyUpgrades = [
  UpgradeDef(
    id: 's4_equipe',
    name: 'Equipe de instalação',
    description: 'Ativa: +1% no Drop/CTO por Técnico.',
    cost: Money(1.5e3),
    effect: ActivateSynergyEffect('s4_tecnico_drop'),
    kind: UpgradeKind.synergy,
    requirement: OwnsGenerator('tecnico', 5),
  ),
  UpgradeDef(
    id: 's1_uplink',
    name: 'Uplink dedicado',
    description: 'Ativa: +2% nas OLTs por Switch L3 de agregação.',
    cost: Money(1.5e9),
    effect: ActivateSynergyEffect('s1_l3_olt'),
    kind: UpgradeKind.synergy,
    requirement: OwnsGenerator('switch_l3', 1),
  ),
  UpgradeDef(
    id: 's2_resolver',
    name: 'Resolver próprio',
    description: 'Ativa: +1% global por Servidor DNS (até +50%).',
    cost: Money(1.5e13),
    effect: ActivateSynergyEffect('s2_dns_global'),
    kind: UpgradeKind.synergy,
    requirement: OwnsGenerator('dns', 1),
  ),
  UpgradeDef(
    id: 's5_autenticacao',
    name: 'Autenticação centralizada',
    description: 'Ativa: +3% no RADIUS por BNG.',
    cost: Money(1.5e14),
    effect: ActivateSynergyEffect('s5_bng_radius'),
    kind: UpgradeKind.synergy,
    requirement: OwnsGenerator('radius', 1),
  ),
  UpgradeDef(
    id: 's3_borda',
    name: 'Conteúdo na borda',
    description: 'Ativa: +10% no Backbone por Cache/CDN (até ×2).',
    cost: Money(1.5e15),
    effect: ActivateSynergyEffect('s3_cdn_backbone'),
    kind: UpgradeKind.synergy,
    requirement: OwnsGenerator('cache_cdn', 1),
  ),
  UpgradeDef(
    id: 's6_cache_ix',
    name: 'Cache no IX',
    description: 'Ativa: +5% no Cache/CDN por IX.',
    cost: Money(1.5e18),
    effect: ActivateSynergyEffect('s6_ix_cdn'),
    kind: UpgradeKind.synergy,
    requirement: OwnsGenerator('ix', 1),
  ),
];

/// Patamares gerados por regra: 4 upgrades "×2" por gerador.
class TierRule {
  const TierRule(this.roman, this.unitsRequired, this.costMultiplier);
  final String roman;
  final int unitsRequired;
  final double costMultiplier;
}

const List<TierRule> tierRules = [
  TierRule('I', 1, 10),
  TierRule('II', 10, 50),
  TierRule('III', 25, 500),
  TierRule('IV', 50, 5000),
];

/// Gera DADOS a partir da tabela de geradores. Nenhuma regra de jogo aqui:
/// só a receita de nome, custo e requisito.
List<UpgradeDef> buildTierUpgrades(List<GeneratorDef> generators) {
  final result = <UpgradeDef>[];
  for (final g in generators) {
    for (final rule in tierRules) {
      result.add(UpgradeDef(
        id: 'tier_${g.id}_${rule.roman.toLowerCase()}',
        name: '${g.name} ${rule.roman}',
        description: '${g.name} ×2.',
        cost: g.baseCost * rule.costMultiplier,
        effect: MultiplyEffect(GeneratorTarget(g.id), 2),
        kind: UpgradeKind.tier,
        requirement: OwnsGenerator(g.id, rule.unitsRequired),
      ));
    }
  }
  return List.unmodifiable(result);
}
