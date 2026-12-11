enum GameSound { click, purchase, event, achievement }

/// Porta de áudio. A implementação atual usa sons do sistema; trocar por
/// assets próprios (ex.: pacote `audioplayers`) = nova implementação.
abstract interface class SoundPlayer {
  void play(GameSound sound);
}

class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();
  @override
  void play(GameSound sound) {}
}
