import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/big_number.dart';
import '../domain/definitions/catalog.dart';
import '../domain/economy.dart';
import '../domain/game_rules.dart';
import '../domain/game_state.dart';
import '../domain/ports/clock.dart';
import '../domain/ports/save_repository.dart';
import 'game_controller.dart';
import 'sound_player.dart';

// ---------------------------------------------------------------------------
// Dependências injetáveis (sobrescritas em main.dart e nos testes)
// ---------------------------------------------------------------------------

final catalogProvider = Provider<GameCatalog>((ref) => GameCatalog.standard());

final rulesProvider =
    Provider<GameRules>((ref) => GameRules(ref.watch(catalogProvider)));

final clockProvider = Provider<Clock>((ref) => const SystemClock());

final randomProvider = Provider<math.Random>((ref) => math.Random());

final soundPlayerProvider =
    Provider<SoundPlayer>((ref) => const SilentSoundPlayer());

/// Sempre sobrescrito em main.dart com a implementação real.
final saveRepositoryProvider = Provider<SaveRepository>(
  (ref) => throw UnimplementedError('saveRepositoryProvider não foi sobrescrito'),
);

/// Estado inicial já com o progresso offline aplicado (calculado em main.dart,
/// antes do primeiro frame).
final initialGameStateProvider = Provider<GameState>(
  (ref) => throw UnimplementedError('initialGameStateProvider não foi sobrescrito'),
);

// ---------------------------------------------------------------------------
// Estado do jogo
// ---------------------------------------------------------------------------

final gameControllerProvider =
    NotifierProvider<GameController, GameState>(GameController.new);

/// R$/s atual. Derivado: só quem lê produção reconstrói quando ela muda.
final productionProvider = Provider<Money>((ref) {
  final state = ref.watch(gameControllerProvider);
  return totalProduction(state, ref.watch(catalogProvider));
});

// ---------------------------------------------------------------------------
// Estado de UI que não vai para o save
// ---------------------------------------------------------------------------

class BuyAmountNotifier extends Notifier<BuyAmount> {
  @override
  BuyAmount build() => BuyAmount.one;

  void select(BuyAmount amount) => state = amount;
}

final buyAmountProvider =
    NotifierProvider<BuyAmountNotifier, BuyAmount>(BuyAmountNotifier.new);

class OfflineReport {
  const OfflineReport(this.gained, this.elapsed);
  final Money gained;
  final Duration elapsed;
}

/// Relatório "enquanto você estava fora". A UI mostra e chama [dismiss].
class OfflineReportNotifier extends Notifier<OfflineReport?> {
  OfflineReportNotifier([this._initial]);
  final OfflineReport? _initial;

  @override
  OfflineReport? build() => _initial;

  void show(OfflineReport report) => state = report;
  void dismiss() => state = null;
}

final offlineReportProvider =
    NotifierProvider<OfflineReportNotifier, OfflineReport?>(
        OfflineReportNotifier.new);

/// Só mostra o relatório se ficou fora pelo menos isto.
const Duration minOfflineToReport = Duration(minutes: 1);

/// Aviso de save recuperado do backup ou corrompido (mostrado uma vez).
enum SaveNotice { none, recoveredFromBackup, corrupted }

final initialSaveNoticeProvider = Provider<SaveNotice>((ref) => SaveNotice.none);
