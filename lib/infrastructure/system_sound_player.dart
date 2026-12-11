import 'package:flutter/services.dart';

import '../application/sound_player.dart';

/// Sons do sistema operacional: zero assets, zero dependências.
///
/// Limitação conhecida: no Android/iOS só existe o "clique" do sistema
/// (`SystemSoundType.alert` só toca no desktop), então todos os sons soam
/// iguais. Para a publicação, trocar por arquivos próprios de licença livre
/// com o pacote `audioplayers`, implementando [SoundPlayer].
class SystemSoundPlayer implements SoundPlayer {
  const SystemSoundPlayer();

  @override
  void play(GameSound sound) {
    SystemSound.play(SystemSoundType.click);
  }
}
