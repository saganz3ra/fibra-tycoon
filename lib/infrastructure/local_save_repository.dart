import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/definitions/catalog.dart';
import '../domain/game_state.dart';
import '../domain/ports/save_repository.dart';
import 'save_codec.dart';

/// Save local em `shared_preferences`, com backup do último save bom.
///
/// Por que duas chaves: se o save atual ficar ilegível (bug de migração,
/// escrita interrompida), o jogador volta ao save de ~30 s atrás em vez de
/// perder tudo (RF17/RNF08). O save ilegível é guardado em
/// [corruptedKey] para diagnóstico, nunca apagado em silêncio.
class LocalSaveRepository implements SaveRepository {
  LocalSaveRepository(this._prefs, this._catalog);

  static const String currentKey = 'save_current';
  static const String backupKey = 'save_backup';
  static const String corruptedKey = 'save_corrupted';

  final SharedPreferences _prefs;
  final GameCatalog _catalog;

  @override
  Future<LoadResult> load() async {
    final current = _prefs.getString(currentKey);
    final backup = _prefs.getString(backupKey);
    if (current == null && backup == null) return const LoadResult();

    final fromCurrent = _tryDecode(current);
    if (fromCurrent != null) return LoadResult(state: fromCurrent);

    if (current != null) await _prefs.setString(corruptedKey, current);

    final fromBackup = _tryDecode(backup);
    if (fromBackup != null) {
      return LoadResult(state: fromBackup, recoveredFromBackup: true);
    }
    return const LoadResult(corrupted: true);
  }

  @override
  Future<void> save(GameState state) async {
    final encoded = jsonEncode(SaveCodec.encode(state));

    // Só promove a backup um save que ainda é legível.
    final previous = _prefs.getString(currentKey);
    if (previous != null && _tryDecode(previous) != null) {
      await _prefs.setString(backupKey, previous);
    }

    final ok = await _prefs.setString(currentKey, encoded);
    if (!ok) throw StateError('shared_preferences recusou a escrita do save');
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(currentKey);
    await _prefs.remove(backupKey);
  }

  GameState? _tryDecode(String? raw) {
    if (raw == null) return null;
    try {
      return SaveCodec.decode(jsonDecode(raw), _catalog);
    } on Object catch (e) {
      // FormatException, TypeError de JSON malformado etc.
      debugPrint('Save ilegível: $e');
      return null;
    }
  }
}
