import '../big_number.dart';
import 'models.dart';

/// Linha "crua" da tabela de geradores. A regra de desbloqueio é derivada da
/// ordem em [buildGenerators], então adicionar um equipamento = adicionar uma
/// linha aqui (RNF03).
class _Row {
  const _Row(this.id, this.name, this.description, this.layer, this.cost,
      this.production);
  final String id;
  final String name;
  final String description;
  final Layer layer;
  final double cost;
  final double production;
}

/// Tabela validada na Fase 0: custo 10x o anterior, produção 7-9x maior,
/// payback crescendo entre 1,13x e 1,43x por degrau.
const List<_Row> _rows = [
  _Row('tecnico', 'Técnico com escada', 'Sobe no poste e resolve.',
      Layer.campo, 15, 0.1),
  _Row('drop_cto', 'Drop/CTO', 'Leva a fibra da caixa até a casa do cliente.',
      Layer.campo, 150, 0.8),
  _Row('splitter', 'Splitter', 'Divide um sinal óptico entre vários clientes.',
      Layer.campo, 1.5e3, 7),
  _Row('olt', 'OLT', 'Concentra as PONs da região.', Layer.acesso, 1.5e4, 60),
  _Row('placa_gpon', 'Placa GPON extra', 'Mais portas PON na mesma OLT.',
      Layer.acesso, 1.5e5, 450),
  _Row('xgs_pon', 'XGS-PON', '10 Gbit/s simétricos na última milha.',
      Layer.acesso, 1.5e6, 3.5e3),
  _Row('switch_l2', 'Switch L2', 'Agrega as OLTs em VLANs.', Layer.agregacao,
      1.5e7, 3e4),
  _Row('switch_l3', 'Switch L3 de agregação', 'Roteia entre os POPs.',
      Layer.agregacao, 1.5e8, 2.5e5),
  _Row('anel', 'Anel de switches', 'Redundância: um rompimento não derruba.',
      Layer.agregacao, 1.5e9, 1.75e6),
  _Row('bng', 'Concentrador PPPoE (BNG)', 'Autentica e entrega IP.',
      Layer.nucleo, 1.5e10, 1.5e7),
  _Row('bgp', 'Roteador de borda BGP', 'Fala com a internet lá fora.',
      Layer.nucleo, 1.5e11, 1.1e8),
  _Row('dns', 'Servidor DNS', 'Resolve nomes rápido e perto do cliente.',
      Layer.servicos, 1.5e12, 9e8),
  _Row('radius', 'Servidor RADIUS', 'Autenticação centralizada.',
      Layer.servicos, 1.5e13, 7e9),
  _Row('cache_cdn', 'Cache/CDN local', 'Vídeo servido de dentro da rede.',
      Layer.servicos, 1.5e14, 6e10),
  _Row('rack', 'Rack de servidores', 'Serviços próprios em escala.',
      Layer.servicos, 1.5e15, 4.5e11),
  _Row('transito', 'Link de trânsito', 'Capacidade contratada para fora.',
      Layer.backbone, 1.5e16, 4e12),
  _Row('ix', 'Ponto de troca de tráfego (IX)', 'Troca tráfego direto com outras redes.',
      Layer.backbone, 1.5e17, 3e13),
  _Row('datacenter', 'Datacenter próprio', 'Energia, refrigeração e espaço.',
      Layer.backbone, 1.5e18, 2.5e14),
  _Row('submarino', 'Cabo submarino', 'Atravessa o oceano.', Layer.endgame,
      1.5e19, 2e15),
  _Row('satelites', 'Constelação de satélites', 'Internet em qualquer lugar.',
      Layer.endgame, 1.5e20, 1.5e16),
];

/// Quantidade do último gerador de uma camada exigida para abrir a próxima.
const int unitsToOpenNextLayer = 5;

/// Quantidade do gerador anterior exigida dentro da mesma camada.
const int unitsWithinLayer = 1;

List<GeneratorDef> buildGenerators() {
  final result = <GeneratorDef>[];
  for (var i = 0; i < _rows.length; i++) {
    final row = _rows[i];
    OwnsGenerator? unlock;
    if (i > 0) {
      final previous = _rows[i - 1];
      final sameLayer = previous.layer == row.layer;
      unlock = OwnsGenerator(
        previous.id,
        sameLayer ? unitsWithinLayer : unitsToOpenNextLayer,
      );
    }
    result.add(GeneratorDef(
      id: row.id,
      name: row.name,
      description: row.description,
      layer: row.layer,
      baseCost: Money(row.cost),
      baseProduction: Money(row.production),
      unlockRequirement: unlock,
    ));
  }
  return List.unmodifiable(result);
}
