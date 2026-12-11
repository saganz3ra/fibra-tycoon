import 'achievements.dart' as a;
import 'events.dart' as e;
import 'generators.dart';
import 'models.dart';
import 'synergies.dart' as s;
import 'upgrades.dart';

/// Todo o conteúdo do jogo, indexado por id.
///
/// É um objeto (e não um monte de constantes globais) para que os testes
/// possam montar um catálogo pequeno e controlado, e para que no futuro o
/// conteúdo possa vir de JSON/remote config sem mudar quem o consome.
class GameCatalog {
  GameCatalog({
    required List<GeneratorDef> generators,
    required List<UpgradeDef> upgrades,
    required List<Synergy> synergies,
    required List<EventDef> events,
    required List<AchievementDef> achievements,
  })  : generators = List.unmodifiable(generators),
        upgrades = List.unmodifiable(upgrades),
        synergies = List.unmodifiable(synergies),
        events = List.unmodifiable(events),
        achievements = List.unmodifiable(achievements),
        _generatorsById = {for (final g in generators) g.id: g},
        _upgradesById = {for (final u in upgrades) u.id: u},
        _synergiesById = {for (final x in synergies) x.id: x},
        _eventsById = {for (final x in events) x.id: x} {
    _validate();
  }

  /// O conteúdo real do jogo.
  factory GameCatalog.standard() {
    final generators = buildGenerators();
    return GameCatalog(
      generators: generators,
      upgrades: [
        ...thematicUpgrades,
        ...synergyUpgrades,
        ...buildTierUpgrades(generators),
      ],
      synergies: s.synergies,
      events: e.events,
      achievements: a.achievements,
    );
  }

  final List<GeneratorDef> generators;
  final List<UpgradeDef> upgrades;
  final List<Synergy> synergies;
  final List<EventDef> events;
  final List<AchievementDef> achievements;

  final Map<String, GeneratorDef> _generatorsById;
  final Map<String, UpgradeDef> _upgradesById;
  final Map<String, Synergy> _synergiesById;
  final Map<String, EventDef> _eventsById;

  GeneratorDef? generator(String id) => _generatorsById[id];
  UpgradeDef? upgrade(String id) => _upgradesById[id];
  Synergy? synergy(String id) => _synergiesById[id];
  EventDef? event(String id) => _eventsById[id];

  /// Falha cedo (na abertura do app e nos testes) se um dado apontar para
  /// um id que não existe. Erro de digitação em conteúdo vira erro de teste,
  /// não bug silencioso em produção.
  void _validate() {
    void check(bool ok, String message) {
      if (!ok) throw StateError('Catálogo inválido: $message');
    }

    check(_generatorsById.length == generators.length, 'id de gerador repetido');
    check(_upgradesById.length == upgrades.length, 'id de upgrade repetido');
    check(_synergiesById.length == synergies.length, 'id de sinergia repetido');

    bool generatorExists(String id) => _generatorsById.containsKey(id);

    for (final g in generators) {
      final req = g.unlockRequirement;
      if (req != null) {
        check(generatorExists(req.generatorId), '${g.id} exige ${req.generatorId}');
      }
    }
    for (final u in upgrades) {
      final req = u.requirement;
      if (req != null) {
        check(generatorExists(req.generatorId), '${u.id} exige ${req.generatorId}');
      }
      final effect = u.effect;
      if (effect is ActivateSynergyEffect) {
        check(_synergiesById.containsKey(effect.synergyId),
            '${u.id} ativa ${effect.synergyId}');
      }
      if (effect is MultiplyEffect) {
        final t = effect.target;
        if (t is GeneratorTarget) {
          check(generatorExists(t.generatorId), '${u.id} mira ${t.generatorId}');
        }
      }
    }
    for (final x in synergies) {
      check(generatorExists(x.sourceId), '${x.id} tem fonte ${x.sourceId}');
      final t = x.target;
      if (t is GeneratorTarget) {
        check(generatorExists(t.generatorId), '${x.id} mira ${t.generatorId}');
      }
    }
    for (final x in events) {
      check(x.weight > 0, '${x.id} tem peso <= 0');
    }
  }
}
