# Fibra Tycoon

Jogo idle/clicker em Flutter: você começa com um técnico encostando a escada no poste e cresce até uma constelação de satélites. São 20 geradores em 7 camadas da rede, 101 upgrades, 6 sinergias, 4 eventos, prestígio por fusão/aquisição e 12 conquistas.

O documento de planejamento (Fase 0) está no Project "Jogo telecom" no claude.ai.

## Como rodar

O repositório traz só `lib/`, `test/`, `assets/` e a configuração. As pastas de plataforma são geradas pelo Flutter:

```bash
# 1. Gera android/ e ios/ sem tocar em lib/ nem test/
flutter create . --platforms=android,ios --org br.com.seunome --project-name fibra_tycoon

# 2. Dependências
flutter pub get

# 3. Testes (domínio, persistência e controller)
flutter test

# 4. Análise estática
flutter analyze

# 5. Ícone e splash (depois do passo 1)
dart run flutter_launcher_icons
dart run flutter_native_splash:create

# 6. Rodar no aparelho/emulador
flutter run
```

Requisitos: Flutter 3.32+ (Dart 3.8+). `extension type` exige Dart 3.3+, e `Color.withValues`/`CardThemeData` exigem Flutter 3.27+.

## Arquitetura

```
lib/
  domain/                 Dart puro: nenhuma importação de Flutter (teste garante)
    big_number.dart         Money (extension type sobre double) + formatador K/M/B/T/Qa...
    economy.dart            custo, lote (PG), máx comprável, pipeline de produção, clique, prestígio, offline
    game_rules.dart         transições puras: tick, clique, compra, eventos, prestígio, offline, conquistas
    game_state.dart         estado imutável
    definitions/            CONTEÚDO como dados: geradores, upgrades, sinergias, eventos, conquistas
    ports/                  interfaces: SaveRepository, Clock
  application/
    game_controller.dart    loop de 10 Hz por delta time, ações do jogador, ciclo de vida, autosave
    providers.dart          injeção de dependências (Riverpod)
    sound_player.dart       porta de áudio
  infrastructure/
    save_codec.dart         JSON versionado + migrações v1 -> v2
    local_save_repository.dart  shared_preferences com backup e quarentena de save corrompido
    system_sound_player.dart
  presentation/
    screens/  widgets/  animations/
  main.dart               composição: escolhe as implementações concretas
test/
  domain/  infrastructure/  application/  fixtures/
```

**Regra de dependência:** `presentation → application → domain ← infrastructure`. O domínio não conhece ninguém, e quem precisa de algo externo (salvar, hora, sorteio) recebe uma interface.

### Como adicionar conteúdo (sem tocar em lógica)
- **Equipamento novo:** uma linha em `domain/definitions/generators.dart`. Desbloqueio e os 4 upgrades de patamar são derivados automaticamente.
- **Upgrade:** um `UpgradeDef` em `upgrades.dart`.
- **Sinergia:** um `Synergy` em `synergies.dart` + um upgrade `ActivateSynergyEffect`.
- **Evento:** um `EventDef` em `events.dart`.
- **Conquista:** um `AchievementDef` em `achievements.dart`.

O `GameCatalog` valida as referências na abertura. Id digitado errado vira erro de teste, não bug silencioso.

### Mudou o formato do save?
1. Incremente `currentSaveVersion` em `save_codec.dart`.
2. Adicione a função `vN → vN+1` em `_migrations`.
3. Adicione `test/fixtures/save_vN.json` e um teste que carrega esse fixture.

## Status por fase

| Fase | Entregue |
| --- | --- |
| 1. Domínio + testes | `Money` e formatador; catálogo data-driven; fórmulas; regras puras; testes de custo, lote, máx, produção com sinergias, clique, offline (limite e tempo negativo), prestígio, payback/balanceamento, eventos, delta time e arquitetura |
| 2. Controller + persistência | loop de 10 Hz por relógio monotônico; autosave de 30 s e no `paused`; offline na abertura e no `resumed`; save versionado com migração v1→v2, backup e quarentena |
| 3. UI + clique | poste e escada em `CustomPainter` com quique; poeira, texto flutuante, tremor e vibração; contador interpolado; lista de geradores x1/x10/x100/máx |
| 4. Upgrades, eventos, prestígio | aba de upgrades; alerta de evento tocável com contagem; chips de bônus ativos; aba de fusão com confirmação |
| 5. Polimento | sons do sistema; diálogo "enquanto você estava fora"; 12 conquistas; configurações (vibração, tremor, sons, apagar progresso); ícone e splash placeholder; `docs/PUBLICACAO.md` |

## Limitações conhecidas e próximos passos

- **Sons:** usam o clique do sistema (todos soam iguais). Trocar por arquivos próprios com `audioplayers`.
- **Arte:** placeholder em código. A interface `LadderAnimator` permite trocar por Rive sem mexer na tela.
- **Anti-cheat:** o save local é editável. Aceitável sem ranking; vira requisito com cloud save.
- **Cloud save:** criar `CloudSaveRepository` + um repositório que sincroniza os dois.
- **Gargalo de capacidade:** implementar como mais um `ProductionModifier` no pipeline de `economy.dart`.
- **Performance:** `totalProduction` percorre os upgrades comprados para cada gerador a cada tick (~20 × ~100 operações, 10×/s). Está longe de ser gargalo; se virar, dá para cachear o multiplicador por gerador e invalidar só na compra.
- **Acessibilidade:** respeitar a opção do sistema "remover animações" (`MediaQuery.disableAnimations`) além da chave de tremor.
