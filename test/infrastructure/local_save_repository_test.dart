import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:fibra_tycoon/domain/definitions/catalog.dart';
import 'package:fibra_tycoon/domain/game_state.dart';
import 'package:fibra_tycoon/infrastructure/local_save_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final catalog = GameCatalog.standard();

  Future<(LocalSaveRepository, SharedPreferences)> make(
      [Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    final prefs = await SharedPreferences.getInstance();
    return (LocalSaveRepository(prefs, catalog), prefs);
  }

  test('sem save: LoadResult vazio', () async {
    final (repo, _) = await make();
    final r = await repo.load();
    expect(r.state, isNull);
    expect(r.corrupted, isFalse);
  });

  test('salva e carrega', () async {
    final (repo, _) = await make();
    await repo.save(GameState(money: const Money(42)));
    final r = await repo.load();
    expect(r.state!.money.value, 42);
    expect(r.recoveredFromBackup, isFalse);
  });

  test('o save anterior vira backup', () async {
    final (repo, prefs) = await make();
    await repo.save(GameState(money: const Money(1)));
    await repo.save(GameState(money: const Money(2)));
    expect(prefs.getString(LocalSaveRepository.backupKey), contains('"money":1'));
  });

  test('save atual corrompido: recupera do backup e guarda o corrompido', () async {
    final (repo, prefs) = await make();
    await repo.save(GameState(money: const Money(1)));
    await repo.save(GameState(money: const Money(2)));
    await prefs.setString(LocalSaveRepository.currentKey, '{isso não é json');

    final r = await repo.load();
    expect(r.state!.money.value, 1);
    expect(r.recoveredFromBackup, isTrue);
    expect(prefs.getString(LocalSaveRepository.corruptedKey), '{isso não é json');
  });

  test('tudo corrompido: avisa em vez de travar', () async {
    final (repo, _) = await make({
      LocalSaveRepository.currentKey: 'lixo',
      LocalSaveRepository.backupKey: '[]',
    });
    final r = await repo.load();
    expect(r.state, isNull);
    expect(r.corrupted, isTrue);
  });

  test('backup nunca recebe um save ilegível', () async {
    final (repo, prefs) = await make({LocalSaveRepository.currentKey: 'lixo'});
    await repo.save(GameState(money: const Money(5)));
    expect(prefs.getString(LocalSaveRepository.backupKey), isNull);
  });
}
