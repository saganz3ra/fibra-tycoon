import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'application/providers.dart';
import 'domain/definitions/catalog.dart';
import 'domain/game_rules.dart';
import 'domain/game_state.dart';
import 'domain/ports/clock.dart';
import 'infrastructure/local_save_repository.dart';
import 'infrastructure/system_sound_player.dart';
import 'presentation/app.dart';

/// Composição da aplicação: aqui (e só aqui) as implementações concretas são
/// escolhidas e injetadas. O resto do app conhece apenas as interfaces.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  final catalog = GameCatalog.standard();
  final rules = GameRules(catalog);
  final repository = LocalSaveRepository(prefs, catalog);
  const clock = SystemClock();
  final random = math.Random();

  // Carrega e aplica o offline ANTES do primeiro frame: o jogador já abre o
  // app com o dinheiro ganho enquanto estava fora (inclusive se o sistema
  // matou o processo em segundo plano).
  final load = await repository.load();
  final now = clock.nowUtc();
  late final GameState initial;
  OfflineReport? report;
  final loaded = load.state;
  if (loaded != null) {
    final result = rules.applyOffline(loaded, now);
    initial = result.state;
    if (result.gained.isPositive && result.elapsed >= minOfflineToReport) {
      report = OfflineReport(result.gained, result.elapsed);
    }
  } else {
    initial = rules.newGame(random).copyWith(lastSeenUtc: now);
  }

  final notice = load.recoveredFromBackup
      ? SaveNotice.recoveredFromBackup
      : load.corrupted
          ? SaveNotice.corrupted
          : SaveNotice.none;

  runApp(
    ProviderScope(
      overrides: [
        catalogProvider.overrideWithValue(catalog),
        rulesProvider.overrideWithValue(rules),
        clockProvider.overrideWithValue(clock),
        randomProvider.overrideWithValue(random),
        saveRepositoryProvider.overrideWithValue(repository),
        soundPlayerProvider.overrideWithValue(const SystemSoundPlayer()),
        initialGameStateProvider.overrideWithValue(initial),
        initialSaveNoticeProvider.overrideWithValue(notice),
        offlineReportProvider.overrideWith(() => OfflineReportNotifier(report)),
      ],
      child: const FibraTycoonApp(),
    ),
  );
}
