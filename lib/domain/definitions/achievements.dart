import '../big_number.dart';
import 'models.dart';

const List<AchievementDef> achievements = [
  AchievementDef(
    id: 'a_primeiro_clique',
    name: 'Primeira escada',
    description: 'Encoste a escada no poste.',
    condition: TotalClicksCondition(1),
  ),
  AchievementDef(
    id: 'a_100_cliques',
    name: 'Braço de técnico',
    description: '100 cliques.',
    condition: TotalClicksCondition(100),
  ),
  AchievementDef(
    id: 'a_1000_cliques',
    name: 'Plantão infinito',
    description: '1.000 cliques.',
    condition: TotalClicksCondition(1000),
  ),
  AchievementDef(
    id: 'a_primeira_olt',
    name: 'Agora é provedor',
    description: 'Compre a primeira OLT.',
    condition: OwnGeneratorCondition('olt', 1),
  ),
  AchievementDef(
    id: 'a_bgp',
    name: 'Sistema autônomo',
    description: 'Compre um Roteador de borda BGP.',
    condition: OwnGeneratorCondition('bgp', 1),
  ),
  AchievementDef(
    id: 'a_datacenter',
    name: 'Dono do prédio',
    description: 'Compre um Datacenter próprio.',
    condition: OwnGeneratorCondition('datacenter', 1),
  ),
  AchievementDef(
    id: 'a_satelite',
    name: 'Cobertura total',
    description: 'Compre uma Constelação de satélites.',
    condition: OwnGeneratorCondition('satelites', 1),
  ),
  AchievementDef(
    id: 'a_milhao',
    name: 'Primeiro milhão',
    description: 'Ganhe R\$ 1 M no total.',
    condition: LifetimeEarningsCondition(Money(1e6)),
  ),
  AchievementDef(
    id: 'a_trilhao',
    name: 'Operadora regional',
    description: 'Ganhe R\$ 1 T no total.',
    condition: LifetimeEarningsCondition(Money(1e12)),
  ),
  AchievementDef(
    id: 'a_chamado',
    name: 'Chamado fechado',
    description: 'Resolva um evento.',
    condition: EventsResolvedCondition(1),
  ),
  AchievementDef(
    id: 'a_50_chamados',
    name: 'Rei do NOC',
    description: 'Resolva 50 eventos.',
    condition: EventsResolvedCondition(50),
  ),
  AchievementDef(
    id: 'a_primeira_venda',
    name: 'Fusão e aquisição',
    description: 'Venda o provedor pela primeira vez.',
    condition: PrestigeCountCondition(1),
  ),
];
