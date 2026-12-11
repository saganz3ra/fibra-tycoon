import 'dart:math' as math;

import 'package:fibra_tycoon/application/providers.dart';
import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/game_rules.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:fibra_tycoon/domain/ports/clock.dart';
import 'package:fibra_tycoon/domain/ports/save_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class InMemorySaveRepository implements SaveRepository {
  GameState? saved;
  int saves = 0;

  @override
  Future<LoadResult> load() async => LoadResult(state: saved);

  @override
  Future<void> save(GameState state) async {
    saved = state;
    saves++;
  }

  @override
  Future<void> clear() async => saved = null;
}

void main() {
  late FakeClock clock;
  late InMemorySaveRepository repo;
  late ProviderContainer container;

  final t0 = DateTime.utc(2026, 12, 11, 12);

  ProviderContainer makeContainer(GameState initial) {
    final c = ProviderContainer(overrides: [
      clockProvider.overrideWithValue(clock),
      randomProvider.overrideWithValue(math.Random(7)),
      saveRepositoryProvider.overrideWithValue(repo),
      initialGameStateProvider.overrideWithValue(initial),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    clock = FakeClock(t0);
    repo = InMemorySaveRepository();
    container = makeContainer(GameState(lastSeenUtc: t0, secondsToNextEvent: 1e9));
  });

  GameState read() => container.read(gameControllerProvider);

  test('clique aplica a economia na hora', () {
    final gained = container.read(gameControllerProvider.notifier).click();
    expect(gained.value, 1);
    expect(read().money.value, 1);
  });

  test('compra respeita o saldo', () {
    final notifier = container.read(gameControllerProvider.notifier);
    expect(notifier.buyGenerator('tecnico', BuyAmount.one), isFalse);
    for (var i = 0; i < 15; i++) {
      notifier.click();
    }
    expect(notifier.buyGenerator('tecnico', BuyAmount.one), isTrue);
    expect(read().ownedOf('tecnico'), 1);
  });

  test('pausar salva com o timestamp do relógio', () async {
    final notifier = container.read(gameControllerProvider.notifier);
    clock.advance(const Duration(minutes: 5));
    await notifier.onPaused();
    expect(repo.saved, isNotNull);
    expect(repo.saved!.lastSeenUtc, t0.add(const Duration(minutes: 5)));
    expect(notifier.isRunning, isFalse);
  });

  test('voltar credita offline e mostra o relatório', () async {
    container = makeContainer(GameState(
      owned: {'tecnico': 10}, // 1 R$/s
      lastSeenUtc: t0,
      secondsToNextEvent: 1e9,
    ));
    final notifier = container.read(gameControllerProvider.notifier);
    await notifier.onPaused();
    clock.advance(const Duration(hours: 2));
    notifier.onResumed();

    expect(read().money.value, closeTo(7200, 1));
    final report = container.read(offlineReportProvider);
    expect(report, isNotNull);
    expect(report!.elapsed, const Duration(hours: 2));
    expect(notifier.isRunning, isTrue);
  });

  test('relógio voltado para trás ao retomar não dá nem tira dinheiro', () async {
    container = makeContainer(GameState(
      owned: {'tecnico': 10},
      money: const Money(100),
      lastSeenUtc: t0,
      secondsToNextEvent: 1e9,
    ));
    final notifier = container.read(gameControllerProvider.notifier);
    await notifier.onPaused();
    clock.advance(const Duration(hours: -3));
    notifier.onResumed();
    expect(read().money.value, closeTo(100, 1));
    expect(container.read(offlineReportProvider), isNull);
  });

  test('debugAdvance usa delta time', () {
    container = makeContainer(GameState(
      owned: {'tecnico': 10},
      secondsToNextEvent: 1e9,
    ));
    container.read(gameControllerProvider.notifier).debugAdvance(60);
    expect(read().money.value, closeTo(60, 1)); // o timer real pode somar um tick
  });
}
