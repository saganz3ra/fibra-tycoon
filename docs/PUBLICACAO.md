# Checklist de publicação na Play Store

Conferido em dezembro de 2026. Políticas do Google mudam: revise as fontes no fim antes de enviar.

## 1. Identidade do app
- [ ] Nome final escolhido e pesquisado na Play Store e no INPI (marca)
- [ ] `applicationId` definitivo em `android/app/build.gradle(.kts)` (ex.: `br.com.seunome.fibratycoon`). **Não dá para mudar depois de publicar.**
- [ ] `version` no `pubspec.yaml` (`0.1.0+1`: o número depois do `+` é o `versionCode` e precisa subir a cada envio)
- [ ] Ícone final em `assets/icon/` → `dart run flutter_launcher_icons`
- [ ] Splash final → `dart run flutter_native_splash:create`

## 2. Requisitos técnicos do Google Play
- [ ] **Target API 36 (Android 16)**, obrigatório para apps novos e atualizações desde 31/08/2026. Confira `targetSdk` no Gradle (o Flutter usa `flutter.targetSdkVersion`; atualize o Flutter se estiver abaixo).
- [ ] Suporte a páginas de memória de 16 KB (exigido para quem mira API 35+). Versões atuais do Flutter já atendem; confira se algum plugin nativo não está desatualizado.
- [ ] `minSdk` 26 (Android 8), conforme RNF13
- [ ] Gerar **Android App Bundle**: `flutter build appbundle --release` (APK não é aceito para app novo)

## 3. Assinatura (segurança)
- [ ] Criar a keystore de upload: `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
- [ ] Criar `android/key.properties` apontando para ela e configurar `signingConfigs` no Gradle
- [ ] **Nunca** versionar `key.properties` nem `*.jks` (já estão no `.gitignore`). Guarde cópia da keystore e da senha fora do PC.
- [ ] Ativar "Assinatura de apps pelo Google Play" no Console (o Google guarda a chave final; a sua é só de upload)

## 4. Ficha da loja
- [ ] Descrição curta (até 80 caracteres) e completa
- [ ] Ícone 512×512, imagem de destaque 1024×500
- [ ] Mínimo de 2 capturas de tela de celular
- [ ] Categoria: Jogos → Casual (ou Simulação)
- [ ] Classificação indicativa (questionário IARC no Console)
- [ ] **Segurança dos dados**: o MVP não coleta nada e não usa rede, então declarar "nenhum dado coletado"
- [ ] Política de privacidade (URL pública), exigida mesmo sem coleta de dados. Uma página simples dizendo que o app não coleta dados basta.
- [ ] Público-alvo: se incluir menores de 13 anos, as regras de "Famílias" se aplicam (anúncios, SDKs). Sem anúncios no MVP, é mais simples marcar 13+.

## 5. Conta pessoal nova: teste fechado obrigatório
Conta pessoal de desenvolvedor criada depois de 13/11/2023 só libera produção depois de um **teste fechado com no mínimo 12 testadores inscritos por 14 dias seguidos**.
- [ ] Juntar 12+ testadores antes de começar (colegas de faculdade, equipe do trabalho)
- [ ] Publicar na faixa "Teste fechado" e manter todos inscritos por 14 dias
- [ ] Coletar feedback de verdade: o formulário de acesso à produção pergunta o que você mudou com base no teste
- [ ] Contar com ~3 semanas entre o primeiro envio e a produção

## 6. Antes de apertar "Enviar"
- [ ] `flutter analyze` sem avisos
- [ ] `flutter test` todo verde
- [ ] Testar em aparelho real: matar o app em segundo plano e reabrir (offline), mudar a hora do aparelho para trás e para frente, girar a tela (deve ficar em retrato)
- [ ] Testar com "Remover animações" ligado nas opções de acessibilidade do Android
- [ ] Trocar os sons do sistema por sons próprios de licença livre (ver `SystemSoundPlayer`)

## Fontes
- Requisito de teste fechado: https://support.google.com/googleplay/android-developer/answer/14151465
- Target API: https://developer.android.com/google/play/requirements/target-sdk
