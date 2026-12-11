import '../domain/big_number.dart';
import '../domain/definitions/catalog.dart';
import '../domain/game_state.dart';

typedef Json = Map<String, Object?>;

/// Versão atual do formato do save. Toda mudança de formato:
/// 1. incrementa esta constante;
/// 2. adiciona a função `vN -> vN+1` em [_migrations];
/// 3. adiciona um fixture JSON da versão antiga em `test/fixtures/`.
const int currentSaveVersion = 2;

/// Cadeia linear de migrações (decisão D6). A chave é a versão de ORIGEM.
///
/// v1 (Fases 1-2): contadores soltos na raiz, sem conquistas nem config.
/// v2 (Fases 4-5): `stats`, `achievements` e `settings`.
final Map<int, Json Function(Json)> _migrations = {
  1: (json) {
    final out = Map<String, Object?>.of(json);
    out['stats'] = {
      'totalClicks': json['totalClicks'] ?? 0,
      'eventsResolved': 0,
      'prestigeCount': json['prestigeCount'] ?? 0,
    };
    out.remove('totalClicks');
    out.remove('prestigeCount');
    out['achievements'] = <String>[];
    out['settings'] = <String, Object?>{};
    out['saveVersion'] = 2;
    return out;
  },
};

/// Converte entre [GameState] e JSON versionado.
///
/// Fica na infraestrutura (e não no domínio) porque o formato do save tem
/// vida própria: renomear um campo no domínio não pode quebrar saves antigos.
abstract final class SaveCodec {
  static Json encode(GameState s) => {
        'saveVersion': currentSaveVersion,
        'money': s.money.value,
        'runEarnings': s.runEarnings.value,
        'lifetimeEarnings': s.lifetimeEarnings.value,
        'shares': s.shares,
        'owned': s.owned,
        'upgrades': s.purchasedUpgrades.toList()..sort(),
        'secondsToNextEvent': s.secondsToNextEvent,
        'stats': {
          'totalClicks': s.stats.totalClicks,
          'eventsResolved': s.stats.eventsResolved,
          'prestigeCount': s.stats.prestigeCount,
        },
        'achievements': s.achievements.toList()..sort(),
        'settings': {
          'haptics': s.settings.hapticsEnabled,
          'screenShake': s.settings.screenShakeEnabled,
          'sound': s.settings.soundEnabled,
        },
        'lastSeenUtc': s.lastSeenUtc?.toUtc().toIso8601String(),
      };

  /// Aplica as migrações até a versão atual.
  static Json migrate(Json json) {
    var version = _int(json['saveVersion'], fallback: 1);
    var current = json;
    while (version < currentSaveVersion) {
      final step = _migrations[version];
      if (step == null) {
        throw FormatException('Sem migração a partir da v$version');
      }
      current = step(current);
      version++;
    }
    return current;
  }

  /// Lê um save de qualquer versão suportada.
  ///
  /// É tolerante com CONTEÚDO (id de gerador removido do jogo é ignorado,
  /// número inválido vira zero) e rígido com ESTRUTURA (raiz que não é um
  /// mapa lança [FormatException], e o repositório tenta o backup).
  ///
  /// Saves de versão FUTURA (downgrade do app) são lidos no melhor esforço:
  /// campos desconhecidos são ignorados.
  static GameState decode(Object? raw, GameCatalog catalog) {
    if (raw is! Map) throw const FormatException('Save não é um objeto JSON');
    final json = migrate(Map<String, Object?>.from(raw));

    final owned = <String, int>{};
    final rawOwned = json['owned'];
    if (rawOwned is Map) {
      rawOwned.forEach((key, value) {
        final count = _int(value);
        if (key is String && catalog.generator(key) != null && count > 0) {
          owned[key] = count;
        }
      });
    }

    final upgrades = _stringSet(json['upgrades'])
        .where((id) => catalog.upgrade(id) != null)
        .toSet();
    final achievementIds = catalog.achievements.map((a) => a.id).toSet();
    final achievements =
        _stringSet(json['achievements']).where(achievementIds.contains).toSet();

    final stats = _map(json['stats']);
    final settings = _map(json['settings']);

    return GameState(
      money: Money(_double(json['money'])),
      runEarnings: Money(_double(json['runEarnings'])),
      lifetimeEarnings: Money(_double(json['lifetimeEarnings'])),
      shares: _int(json['shares']),
      owned: owned,
      purchasedUpgrades: upgrades,
      secondsToNextEvent: _double(json['secondsToNextEvent'], fallback: 300),
      stats: GameStats(
        totalClicks: _int(stats['totalClicks']),
        eventsResolved: _int(stats['eventsResolved']),
        prestigeCount: _int(stats['prestigeCount']),
      ),
      achievements: achievements,
      settings: GameSettings(
        hapticsEnabled: _bool(settings['haptics'], fallback: true),
        screenShakeEnabled: _bool(settings['screenShake'], fallback: true),
        soundEnabled: _bool(settings['sound'], fallback: true),
      ),
      lastSeenUtc: _date(json['lastSeenUtc']),
    );
  }

  // --- leitura defensiva ----------------------------------------------------

  static double _double(Object? v, {double fallback = 0}) {
    if (v is num) {
      final d = v.toDouble();
      if (d.isFinite && d >= 0) return d;
    }
    return fallback;
  }

  static int _int(Object? v, {int fallback = 0}) {
    if (v is int && v >= 0) return v;
    if (v is double && v.isFinite && v >= 0) return v.floor();
    return fallback;
  }

  static Map<Object?, Object?> _map(Object? v) =>
      v is Map ? Map<Object?, Object?>.from(v) : const <Object?, Object?>{};

  static bool _bool(Object? v, {required bool fallback}) =>
      v is bool ? v : fallback;

  static Set<String> _stringSet(Object? v) =>
      v is List ? v.whereType<String>().toSet() : <String>{};

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;
}
