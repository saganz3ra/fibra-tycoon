import '../game_state.dart';

/// Resultado de uma carga de save.
class LoadResult {
  const LoadResult({
    this.state,
    this.recoveredFromBackup = false,
    this.corrupted = false,
  });

  /// `null` = não havia save (ou nenhum era legível).
  final GameState? state;

  /// O save principal estava ilegível e usamos o backup.
  final bool recoveredFromBackup;

  /// Nenhum save legível, mas havia algo gravado: o jogador deve ser avisado.
  final bool corrupted;
}

/// Porta de persistência. O domínio e o controller só conhecem esta
/// interface; a implementação (local hoje, Firebase no futuro) é injetada.
abstract interface class SaveRepository {
  Future<LoadResult> load();
  Future<void> save(GameState state);
  Future<void> clear();
}
