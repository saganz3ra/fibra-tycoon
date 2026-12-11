import 'dart:convert';
import 'dart:io';

import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/catalog.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:fibra_tycoon/infrastructure/save_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = GameCatalog.standard();

  test('ida e volta preserva o estado persistente', () {
    final original = GameState(
      money: const Money(1.5e20),
      runEarnings: const Money(2e20),
      lifetimeEarnings: const Money(9e25),
      shares: 42,
      owned: {'tecnico': 100, 'satelites': 3},
      purchasedUpgrades: {'u01_fusionadora', 's1_uplink'},
      secondsToNextEvent: 77,
      stats: const GameStats(totalClicks: 9, eventsResolved: 4, prestigeCount: 2),
      achievements: {'a_primeiro_clique'},
      settings: const GameSettings(hapticsEnabled: false, soundEnabled: false),
      lastSeenUtc: DateTime.utc(2026, 12, 11, 15, 30),
    );
    final json = jsonDecode(jsonEncode(SaveCodec.encode(original)));
    final decoded = SaveCodec.decode(json, catalog);

    expect(decoded.money, original.money);
    expect(decoded.runEarnings, original.runEarnings);
    expect(decoded.lifetimeEarnings, original.lifetimeEarnings);
    expect(decoded.shares, 42);
    expect(decoded.owned, original.owned);
    expect(decoded.purchasedUpgrades, original.purchasedUpgrades);
    expect(decoded.secondsToNextEvent, 77);
    expect(decoded.stats.eventsResolved, 4);
    expect(decoded.achievements, original.achievements);
    expect(decoded.settings.hapticsEnabled, isFalse);
    expect(decoded.settings.screenShakeEnabled, isTrue);
    expect(decoded.lastSeenUtc, original.lastSeenUtc);
  });

  test('save v1 migra para a versão atual', () {
    final raw = jsonDecode(File('test/fixtures/save_v1.json').readAsStringSync());
    final migrated = SaveCodec.migrate(Map<String, Object?>.from(raw as Map));
    expect(migrated['saveVersion'], currentSaveVersion);

    final s = SaveCodec.decode(raw, catalog);
    expect(s.money.value, 1234.5);
    expect(s.shares, 2);
    expect(s.stats.totalClicks, 321);
    expect(s.stats.prestigeCount, 1);
    expect(s.stats.eventsResolved, 0);
    expect(s.achievements, isEmpty);
    expect(s.settings.soundEnabled, isTrue);
    expect(s.lastSeenUtc, DateTime.utc(2026, 12, 1, 10));
  });

  test('conteúdo removido do jogo é ignorado sem quebrar', () {
    final raw = jsonDecode(File('test/fixtures/save_v1.json').readAsStringSync());
    final s = SaveCodec.decode(raw, catalog);
    expect(s.owned.keys, unorderedEquals(['tecnico', 'drop_cto']));
    expect(s.purchasedUpgrades, {'u01_fusionadora'});
  });

  test('valores inválidos viram padrão seguro', () {
    final s = SaveCodec.decode({
      'saveVersion': currentSaveVersion,
      'money': -50,
      'shares': 'muitas',
      'owned': {'tecnico': -3, 'olt': 2.9},
      'lastSeenUtc': 'ontem',
    }, catalog);
    expect(s.money, Money.zero);
    expect(s.shares, 0);
    expect(s.owned, {'olt': 2});
    expect(s.lastSeenUtc, isNull);
  });

  test('estrutura inválida lança FormatException', () {
    expect(() => SaveCodec.decode([1, 2, 3], catalog), throwsFormatException);
    expect(() => SaveCodec.decode(null, catalog), throwsFormatException);
  });
}
