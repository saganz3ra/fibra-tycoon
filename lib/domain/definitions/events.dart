import 'models.dart';

/// Intervalo entre eventos: sorteado uniformemente neste intervalo.
const Duration minEventInterval = Duration(minutes: 3);
const Duration maxEventInterval = Duration(minutes: 8);

/// Os 4 eventos da Fase 0. Sem `onIgnore` no MVP: ignorar só perde o bônus.
const List<EventDef> events = [
  EventDef(
    id: 'e1_los',
    titleTemplate: 'LOS na CTO-{nnn}!',
    description: 'Rompimento de fibra. Resolva o chamado: produção ×7 por 30 s.',
    weight: 50,
    tapWindow: Duration(seconds: 8),
    onTap: TimedMultiplierEffect(GlobalTarget(), 7, Duration(seconds: 30)),
  ),
  EventDef(
    id: 'e2_escalado',
    titleTemplate: 'Chamado escalado do N1',
    description: 'O N1 travou. Assuma: clique ×20 por 15 s.',
    weight: 25,
    tapWindow: Duration(seconds: 10),
    onTap: TimedMultiplierEffect(ClickTarget(), 20, Duration(seconds: 15)),
  ),
  EventDef(
    id: 'e3_pico',
    titleTemplate: 'Pico de tráfego no horário nobre',
    description: 'Todo mundo no streaming. Fature na hora.',
    weight: 15,
    tapWindow: Duration(seconds: 8),
    onTap: InstantCashEffect(fractionOfBalance: 0.15, secondsOfProduction: 900),
  ),
  EventDef(
    id: 'e4_latencia',
    titleTemplate: 'Cliente reclamando de latência',
    description: 'Ajuste o roteamento: Serviços ×3 por 60 s.',
    weight: 10,
    tapWindow: Duration(seconds: 10),
    onTap: TimedMultiplierEffect(
        LayerTarget(Layer.servicos), 3, Duration(seconds: 60)),
  ),
];
