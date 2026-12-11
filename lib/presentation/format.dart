import '../domain/definitions/catalog.dart';
import '../domain/definitions/models.dart';

/// "2 h 15 min", "45 min", "30 s".
String formatDuration(Duration d) {
  if (d.inHours >= 1) {
    final minutes = d.inMinutes.remainder(60);
    return minutes == 0 ? '${d.inHours} h' : '${d.inHours} h $minutes min';
  }
  if (d.inMinutes >= 1) return '${d.inMinutes} min';
  return '${d.inSeconds} s';
}

/// Nome legível do alvo de um efeito.
String targetLabel(EffectTarget target, GameCatalog catalog) => switch (target) {
      GlobalTarget() => 'produção',
      ClickTarget() => 'clique',
      LayerTarget(:final layer) => layer.label,
      GeneratorTarget(:final generatorId) =>
        catalog.generator(generatorId)?.name ?? generatorId,
    };

/// "×2", "×1,5".
String formatFactor(double factor) {
  final text = factor == factor.roundToDouble()
      ? factor.toStringAsFixed(0)
      : factor.toStringAsFixed(1);
  return '×${text.replaceAll('.', ',')}';
}
