import 'big_number.dart';
import 'definitions/models.dart';

/// Bônus temporário de um evento resolvido.
class ActiveEffect {
  const ActiveEffect({
    required this.eventId,
    required this.effect,
    required this.remainingSeconds,
  });

  final String eventId;
  final TimedMultiplierEffect effect;
  final double remainingSeconds;

  ActiveEffect withRemaining(double seconds) =>
      ActiveEffect(eventId: eventId, effect: effect, remainingSeconds: seconds);
}

/// Alerta na tela esperando o toque do jogador.
class PendingEvent {
  const PendingEvent({
    required this.eventId,
    required this.title,
    required this.x,
    required this.y,
    required this.remainingSeconds,
  });

  final String eventId;
  final String title;

  /// Posição relativa (0..1) dentro da área do poste.
  final double x;
  final double y;
  final double remainingSeconds;

  PendingEvent withRemaining(double seconds) => PendingEvent(
        eventId: eventId,
        title: title,
        x: x,
        y: y,
        remainingSeconds: seconds,
      );
}

class GameStats {
  const GameStats({
    this.totalClicks = 0,
    this.eventsResolved = 0,
    this.prestigeCount = 0,
  });

  final int totalClicks;
  final int eventsResolved;
  final int prestigeCount;

  GameStats copyWith({int? totalClicks, int? eventsResolved, int? prestigeCount}) =>
      GameStats(
        totalClicks: totalClicks ?? this.totalClicks,
        eventsResolved: eventsResolved ?? this.eventsResolved,
        prestigeCount: prestigeCount ?? this.prestigeCount,
      );
}

class GameSettings {
  const GameSettings({
    this.hapticsEnabled = true,
    this.screenShakeEnabled = true,
    this.soundEnabled = true,
  });

  final bool hapticsEnabled;
  final bool screenShakeEnabled;
  final bool soundEnabled;

  GameSettings copyWith({
    bool? hapticsEnabled,
    bool? screenShakeEnabled,
    bool? soundEnabled,
  }) =>
      GameSettings(
        hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
        screenShakeEnabled: screenShakeEnabled ?? this.screenShakeEnabled,
        soundEnabled: soundEnabled ?? this.soundEnabled,
      );
}

/// Sentinela para `copyWith` distinguir "não mudar" de "mudar para null".
const Object _unset = Object();

/// Estado completo do jogo. Imutável: toda mudança cria um novo objeto.
///
/// Por que imutável: o Riverpod notifica a UI comparando a referência do
/// estado. Com um objeto mutável, um `state.money += x` não notificaria
/// ninguém, e testes ficariam dependentes de ordem de execução.
///
/// Decisão D2 revisada: classes escritas à mão em vez de `freezed`, para o
/// projeto compilar logo após `flutter pub get`, sem `build_runner`. O custo
/// é escrever `copyWith`; não sobrescrevemos `==` porque a UI só precisa de
/// identidade (cada mudança gera um objeto novo).
class GameState {
  GameState({
    Money money = Money.zero,
    Money runEarnings = Money.zero,
    Money lifetimeEarnings = Money.zero,
    int shares = 0,
    Map<String, int> owned = const {},
    Set<String> purchasedUpgrades = const {},
    List<ActiveEffect> activeEffects = const [],
    PendingEvent? pendingEvent,
    double secondsToNextEvent = 300,
    GameStats stats = const GameStats(),
    Set<String> achievements = const {},
    GameSettings settings = const GameSettings(),
    DateTime? lastSeenUtc,
  }) : this._raw(
          money: money,
          runEarnings: runEarnings,
          lifetimeEarnings: lifetimeEarnings,
          shares: shares,
          owned: Map.unmodifiable(owned),
          purchasedUpgrades: Set.unmodifiable(purchasedUpgrades),
          activeEffects: List.unmodifiable(activeEffects),
          pendingEvent: pendingEvent,
          secondsToNextEvent: secondsToNextEvent,
          stats: stats,
          achievements: Set.unmodifiable(achievements),
          settings: settings,
          lastSeenUtc: lastSeenUtc,
        );

  /// Recebe coleções JÁ imutáveis. O `copyWith` usa este construtor para
  /// reaproveitar as coleções que não mudaram: assim a referência de
  /// `achievements` (por exemplo) só muda quando uma conquista é
  /// desbloqueada, e quem faz `select` nela não é notificado a cada tick.
  const GameState._raw({
    required this.money,
    required this.runEarnings,
    required this.lifetimeEarnings,
    required this.shares,
    required this.owned,
    required this.purchasedUpgrades,
    required this.activeEffects,
    required this.pendingEvent,
    required this.secondsToNextEvent,
    required this.stats,
    required this.achievements,
    required this.settings,
    required this.lastSeenUtc,
  });

  /// Saldo atual.
  final Money money;

  /// Total ganho nesta run (desde o último prestígio).
  final Money runEarnings;

  /// Total ganho na vida, somando todas as runs. Base do prestígio.
  final Money lifetimeEarnings;

  /// Ações já recebidas.
  final int shares;

  final Map<String, int> owned;
  final Set<String> purchasedUpgrades;
  final List<ActiveEffect> activeEffects;
  final PendingEvent? pendingEvent;
  final double secondsToNextEvent;
  final GameStats stats;
  final Set<String> achievements;
  final GameSettings settings;

  /// Último momento (relógio de parede, UTC) em que o jogo estava aberto.
  /// Base do cálculo de progresso offline.
  final DateTime? lastSeenUtc;

  int ownedOf(String generatorId) => owned[generatorId] ?? 0;

  bool hasUpgrade(String upgradeId) => purchasedUpgrades.contains(upgradeId);

  GameState copyWith({
    Money? money,
    Money? runEarnings,
    Money? lifetimeEarnings,
    int? shares,
    Map<String, int>? owned,
    Set<String>? purchasedUpgrades,
    List<ActiveEffect>? activeEffects,
    Object? pendingEvent = _unset,
    double? secondsToNextEvent,
    GameStats? stats,
    Set<String>? achievements,
    GameSettings? settings,
    Object? lastSeenUtc = _unset,
  }) {
    return GameState._raw(
      money: money ?? this.money,
      runEarnings: runEarnings ?? this.runEarnings,
      lifetimeEarnings: lifetimeEarnings ?? this.lifetimeEarnings,
      shares: shares ?? this.shares,
      owned: owned == null ? this.owned : Map.unmodifiable(owned),
      purchasedUpgrades: purchasedUpgrades == null
          ? this.purchasedUpgrades
          : Set.unmodifiable(purchasedUpgrades),
      activeEffects:
          activeEffects == null ? this.activeEffects : List.unmodifiable(activeEffects),
      pendingEvent: identical(pendingEvent, _unset)
          ? this.pendingEvent
          : pendingEvent as PendingEvent?,
      secondsToNextEvent: secondsToNextEvent ?? this.secondsToNextEvent,
      stats: stats ?? this.stats,
      achievements:
          achievements == null ? this.achievements : Set.unmodifiable(achievements),
      settings: settings ?? this.settings,
      lastSeenUtc: identical(lastSeenUtc, _unset)
          ? this.lastSeenUtc
          : lastSeenUtc as DateTime?,
    );
  }
}
