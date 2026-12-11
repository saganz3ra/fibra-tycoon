import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/events.dart' as ev;
import 'package:fibra_tycoon/domain/definitions/models.dart';
import 'package:fibra_tycoon/domain/economy.dart';
import 'package:fibra_tycoon/domain/game_rules.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 11, 12);
  final rules = GameRules(standard);

  group('offlineElapsed', () {
    test('sem timestamp salvo = zero', () {
      expect(offlineElapsed(null, t0), Duration.zero);
    });

    test('tempo normal é contado', () {
      expect(offlineElapsed(t0, t0.add(const Duration(hours: 2))),
          const Duration(hours: 2));
    });

    test('limite máximo de 8 h', () {
      expect(offlineElapsed(t0, t0.add(const Duration(hours: 20))),
          const Duration(hours: 8));
      expect(offlineElapsed(t0, t0.add(const Duration(days: 400))),
          const Duration(hours: 8));
    });

    test('relógio voltado para trás (tempo negativo) = zero', () {
      expect(offlineElapsed(t0, t0.subtract(const Duration(hours: 3))),
          Duration.zero);
    });

    test('exatamente 8 h passa inteiro', () {
      expect(offlineElapsed(t0, t0.add(const Duration(hours: 8))),
          const Duration(hours: 8));
    });
  });

  group('applyOffline', () {
    test('credita produção × segundos e atualiza o timestamp', () {
      final s = GameState(owned: {'tecnico': 10}, lastSeenUtc: t0); // 1 R$/s
      final now = t0.add(const Duration(hours: 1));
      final r = rules.applyOffline(s, now);
      expect(r.gained.value, closeTo(3600, 1e-6));
      expect(r.state.money.value, closeTo(3600, 1e-6));
      expect(r.state.lifetimeEarnings.value, closeTo(3600, 1e-6));
      expect(r.state.lastSeenUtc, now);
      expect(r.elapsed, const Duration(hours: 1));
    });

    test('com teto: 20 h fora rende só 8 h', () {
      final s = GameState(owned: {'tecnico': 10}, lastSeenUtc: t0);
      final r = rules.applyOffline(s, t0.add(const Duration(hours: 20)));
      expect(r.gained.value, closeTo(8 * 3600, 1e-6));
    });

    test('relógio voltado para trás não tira dinheiro', () {
      final s = GameState(
        owned: {'tecnico': 10},
        money: const Money(500),
        lastSeenUtc: t0,
      );
      final r = rules.applyOffline(s, t0.subtract(const Duration(days: 1)));
      expect(r.gained, Money.zero);
      expect(r.state.money.value, 500);
    });

    test('eventos não contam offline e são limpos ao voltar', () {
      final e1 = ev.events.firstWhere((e) => e.id == 'e1_los');
      final s = GameState(
        owned: {'tecnico': 10},
        lastSeenUtc: t0,
        activeEffects: [
          ActiveEffect(
            eventId: e1.id,
            effect: e1.onTap as TimedMultiplierEffect,
            remainingSeconds: 30,
          ),
        ],
        pendingEvent: const PendingEvent(
            eventId: 'e1_los', title: 'x', x: 0.5, y: 0.5, remainingSeconds: 5),
      );
      final r = rules.applyOffline(s, t0.add(const Duration(seconds: 100)));
      expect(r.gained.value, closeTo(100, 1e-9)); // sem o ×7
      expect(r.state.activeEffects, isEmpty);
      expect(r.state.pendingEvent, isNull);
    });
  });
}
