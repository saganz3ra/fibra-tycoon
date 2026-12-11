import 'models.dart';

/// As 6 sinergias da Fase 0. Todas começam desligadas e são ativadas pelos
/// upgrades em `synergyUpgrades`.
const List<Synergy> synergies = [
  Synergy(
    id: 's1_l3_olt',
    name: 'Uplink dedicado',
    sourceId: 'switch_l3',
    target: GeneratorTarget('olt'),
    bonusPerUnit: 0.02,
  ),
  Synergy(
    id: 's2_dns_global',
    name: 'Resolver próprio',
    sourceId: 'dns',
    target: GlobalTarget(),
    bonusPerUnit: 0.01,
    cap: 0.5,
  ),
  Synergy(
    id: 's3_cdn_backbone',
    name: 'Conteúdo na borda',
    sourceId: 'cache_cdn',
    target: LayerTarget(Layer.backbone),
    bonusPerUnit: 0.10,
    cap: 1.0,
  ),
  Synergy(
    id: 's4_tecnico_drop',
    name: 'Equipe de instalação',
    sourceId: 'tecnico',
    target: GeneratorTarget('drop_cto'),
    bonusPerUnit: 0.01,
  ),
  Synergy(
    id: 's5_bng_radius',
    name: 'Autenticação centralizada',
    sourceId: 'bng',
    target: GeneratorTarget('radius'),
    bonusPerUnit: 0.03,
  ),
  Synergy(
    id: 's6_ix_cdn',
    name: 'Cache no IX',
    sourceId: 'ix',
    target: GeneratorTarget('cache_cdn'),
    bonusPerUnit: 0.05,
  ),
];
