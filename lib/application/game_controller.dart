import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/big_number.dart';
import '../domain/game_rules.dart';
import '../domain/game_state.dart';
import '../domain/ports/clock.dart';
import '../domain/ports/save_repository.dart';
import 'providers.dart';
import 'sound_player.dart';

/// Orquestra o jogo: decide QUANDO cada regra do domínio roda (timer, toque,
/// ciclo de vida do app) e cuida dos efeitos colaterais (salvar, tocar som).
///
/// Não contém fórmula nenhuma: tudo que é regra mora em `GameRules`.
class GameController extends Notifier<GameState> {
  /// Lógica a ~10 Hz. A UI interpola o contador para parecer fluida.
  static const Duration tickInterval = Duration(milliseconds: 100);
  static const Duration autosaveInterval = Duration(seconds: 30);

  late GameRules _rules;
  late Clock _clock;
  late math.Random _random;
  late SaveRepository _repository;
  late SoundPlayer _sound;

  Timer? _tickTimer;
  Timer? _autosaveTimer;

  /// Relógio MONOTÔNICO para o delta do loop (decisão D3): ao contrário de
  /// `DateTime.now()`, não pula quando o usuário mexe na hora do aparelho.
  final Stopwatch _stopwatch = Stopwatch();
  Duration _lastElapsed = Duration.zero;

  /// Serializa os saves: um nunca começa antes do anterior terminar.
  Future<void> _saveChain = Future<void>.value();

  bool get isRunning => _tickTimer != null;

  @override
  GameState build() {
    // `read` e não `watch`: estas dependências não mudam durante o jogo, e
    // um `watch` faria o build rodar de novo e recriar o estado do zero.
    _rules = ref.read(rulesProvider);
    _clock = ref.read(clockProvider);
    _random = ref.read(randomProvider);
    _repository = ref.read(saveRepositoryProvider);
    _sound = ref.read(soundPlayerProvider);

    ref.onDispose(_stopLoop);
    _startLoop();
    return ref.read(initialGameStateProvider);
  }

  // -------------------------------------------------------------------------
  // Loop
  // -------------------------------------------------------------------------

  void _startLoop() {
    if (_tickTimer != null) return;
    _stopwatch
      ..reset()
      ..start();
    _lastElapsed = Duration.zero;
    _tickTimer = Timer.periodic(tickInterval, (_) => _onTick());
    _autosaveTimer = Timer.periodic(autosaveInterval, (_) => saveNow());
  }

  void _stopLoop() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _autosaveTimer?.cancel();
    _autosaveTimer = null;
    _stopwatch.stop();
  }

  void _onTick() {
    final elapsed = _stopwatch.elapsed;
    final dt = (elapsed - _lastElapsed).inMicroseconds /
        Duration.microsecondsPerSecond;
    _lastElapsed = elapsed;

    final before = state;
    final after = _rules.tick(before, dt, _random);
    if (before.pendingEvent == null && after.pendingEvent != null) {
      _playSound(GameSound.event, after);
    }
    if (after.achievements.length > before.achievements.length) {
      _playSound(GameSound.achievement, after);
    }
    state = after;
  }

  /// Só para testes: avança o jogo sem esperar o timer.
  @visibleForTesting
  void debugAdvance(double seconds) =>
      state = _rules.tick(state, seconds, _random);

  // -------------------------------------------------------------------------
  // Ações do jogador
  // -------------------------------------------------------------------------

  /// Aplica o clique NA HORA e devolve o ganho, para o texto flutuante.
  /// A animação nunca é aguardada: nenhum clique se perde (RNF07).
  Money click() {
    final result = _rules.click(state);
    state = result.state;
    _playSound(GameSound.click, result.state);
    return result.gained;
  }

  bool buyGenerator(String generatorId, BuyAmount amount) {
    final next = _rules.buyGenerator(state, generatorId, amount);
    if (next == null) return false;
    state = next;
    _playSound(GameSound.purchase, next);
    return true;
  }

  bool buyUpgrade(String upgradeId) {
    final next = _rules.buyUpgrade(state, upgradeId);
    if (next == null) return false;
    state = next;
    _playSound(GameSound.purchase, next);
    return true;
  }

  void resolveEvent() {
    if (state.pendingEvent == null) return;
    state = _rules.resolveEvent(state);
    _playSound(GameSound.purchase, state);
  }

  /// Vende o provedor e salva na hora (é a ação mais cara de perder).
  bool prestige() {
    final next = _rules.prestige(state, _random);
    if (next == null) return false;
    state = next;
    unawaited(saveNow());
    return true;
  }

  void updateSettings(GameSettings settings) {
    state = state.copyWith(settings: settings);
    unawaited(saveNow());
  }

  Future<void> resetGame() async {
    await _repository.clear();
    state = _rules.newGame(_random).copyWith(
      settings: state.settings,
      lastSeenUtc: _clock.nowUtc(),
    );
  }

  // -------------------------------------------------------------------------
  // Ciclo de vida do app
  // -------------------------------------------------------------------------

  /// App foi para segundo plano: para o loop, marca a hora e salva.
  Future<void> onPaused() async {
    if (!isRunning) return;
    _stopLoop();
    state = state.copyWith(lastSeenUtc: _clock.nowUtc());
    await saveNow();
  }

  /// App voltou: credita o tempo fora (com teto) e retoma o loop.
  void onResumed() {
    if (isRunning) return;
    final result = _rules.applyOffline(state, _clock.nowUtc());
    state = result.state;
    if (result.gained.isPositive && result.elapsed >= minOfflineToReport) {
      ref
          .read(offlineReportProvider.notifier)
          .show(OfflineReport(result.gained, result.elapsed));
    }
    _startLoop();
  }

  // -------------------------------------------------------------------------
  // Persistência
  // -------------------------------------------------------------------------

  /// Salva uma cópia com o timestamp atual. Não altera o estado da UI.
  Future<void> saveNow() {
    final snapshot = state.copyWith(lastSeenUtc: _clock.nowUtc());
    return _saveChain = _saveChain.then((_) async {
      try {
        await _repository.save(snapshot);
      } on Object catch (e, st) {
        // Falha de save não pode derrubar o jogo; tenta de novo no próximo.
        debugPrint('Falha ao salvar: $e\n$st');
      }
    });
  }

  void _playSound(GameSound sound, GameState s) {
    if (s.settings.soundEnabled) _sound.play(sound);
  }
}
