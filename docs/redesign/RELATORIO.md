# Redesign eBoleia Motorista — Relatório

Branch: `feature/eboleia-motorista-redesign` (criada a partir de `claude/modest-maxwell-fn3eji`).
Nenhum workflow do GitHub Actions, segredo, configuração do Firebase ou identificador técnico
(package name, bundle ID, ids do Firebase, id do canal de notificações `hexaride`) foi alterado.
Não foi feito nenhum deployment.

## 1. Resumo

- **Design System centralizado** em `lib/core/` (cores, tipografia Montserrat, espaçamento na grelha 4/8,
  raios 12/16/24, sombras, tema claro e escuro) e ligado ao tema legado: `lightTheme`/`darkTheme`,
  `styles.dart` e `dimensions.dart` passam a derivar do novo sistema, pelo que todos os ecrãs que usam
  `Theme.of(context)`, `textRegular/textBold…` e `Dimensions` herdam a nova identidade sem alteração de lógica.
- **Nome oficial** "eBoleia Motorista" no Android (`android:label`), iOS (`CFBundleDisplayName`/`CFBundleName`),
  Web/PWA (`index.html`, `manifest.json`) e em `AppConstants.appName`.
- **Splash animado** em Flutter (`AnimationController` + `CustomPainter` + `PathMetric`, sem GIF e sem
  atrasos artificiais), com as fases pedidas e respeito por "reduzir movimento"; splash nativo Android 12+
  (`values-v31`), Android antigo, iOS (`LaunchScreen.storyboard`) e Web (`#boot-splash`).
- **Ícones e logótipos** do Brand Kit em launcher Android (adaptativo), iOS, macOS, favicon e PWA;
  ícone de notificação branco (volante); marcadores do mapa do kit.
- **Biblioteca de componentes** e ecrãs principais (Início, pedidos de viagem, navegação inferior,
  autenticação, estados vazios) redesenhados.
- **Português (Angola)**: `assets/language/pt.json` completo (1118 chaves, grafia anterior ao Acordo
  Ortográfico), registado como idioma predefinido em instalações novas; o mecanismo i18n mantém-se
  (inglês continua a ser a base de recurso e o árabe continua disponível).

## 2. Paleta, tipografia e medidas

| Token | Valor |
|---|---|
| Primária | `#FF7900` · escura `#E65100` · suave `#FFF0E0` |
| Neutros | `#111111`, `#FFFFFF`, `#F5F5F5`, `#757575`, `#E0E0E0` |
| Semânticas | sucesso `#28A745`, erro `#E53935`, aviso `#FFB300`, informação `#2196F3` |
| Tipografia | Montserrat 400/500/600/700 — Display 32, H1 28, H2 24, H3 20, Subtítulo 18, Corpo L 16, Corpo 14, Legenda 12, Botão 16 |
| Espaçamento | 4, 8, 12, 16, 24, 32, 48 |
| Raios | botões/campos 12, cartões 16, modais 24 |
| Alturas | botões e campos 52 (acções do motorista 56), alvo táctil mínimo 48 |

Os papéis do `colorScheme` usados pelo código legado mantêm o mesmo significado funcional
(ex.: `surfaceTint` = sucesso, `secondaryContainer` = erro, `surfaceContainer` = informação).

## 3. Ficheiros criados

- `lib/core/theme/`: `app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_radius.dart`,
  `app_shadows.dart`, `app_theme.dart`
- `lib/core/constants/app_assets.dart` (`AppAssets`, `AppIcons`)
- `lib/core/animations/splash_animation.dart`
- `lib/core/widgets/`: `app_icon.dart`, `app_button.dart`, `app_text_field.dart`, `app_card.dart`
  (cartão, estatística, saldo, linha de informação), `app_status_badge.dart`, `app_bottom_sheet.dart`
  (bottom sheet e modal de confirmação), `app_bottom_navigation.dart`, `app_loading.dart` (indicador e
  skeleton), `app_empty_state.dart` (vazio, sem ligação, erro), `app_availability_switch.dart`,
  `app_feedback.dart`, `app_measure_size.dart`
- `lib/features/home/widgets/home_earnings_summary_widget.dart`
- `assets/brand/`, `assets/illustrations/{auth,empty,status}/`, `assets/map/`,
  `assets/icons/black/<categoria>/` (58 SVG + licença Font Awesome), `assets/fonts/Montserrat-*.ttf` (+ OFL),
  `assets/language/pt.json`, `assets/image/angola.png`
- Android: `res/values/colors.xml`, `res/values-v31/styles.xml`, `res/values-night-v31/styles.xml`,
  `mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_foreground.png` por densidade
- `test/design_system_test.dart`
- Ferramentas de desenvolvimento (não entram no bundle): `tool/branding/rebrand_assets.py`,
  `tool/preview/design_system_preview.dart`, `tool/preview/screens_preview.dart`

## 4. Ficheiros alterados (código)

Tema/estilos: `lib/theme/light_theme.dart`, `dark_theme.dart`, `custom_theme_colors.dart`,
`lib/util/styles.dart`, `dimensions.dart`, `images.dart`, `app_constants.dart`, `pubspec.yaml`.

Widgets comuns: `app_bar_widget.dart`, `button_widget.dart`, `custom_text_field.dart`,
`text_field_widget.dart`, `no_data_widget.dart`.

Ecrãs: `main.dart` (barra de estado, splash na Web), `splash_screen.dart`, `dashboard_screen.dart`
(navegação inferior), `profile_menu_screen.dart` (menu lateral), `home_screen.dart`,
`profile_info_card_widget.dart`, `customer_ride_request_card_widget.dart`, `customer_info_widget.dart`,
`sign_in_screen.dart`, `sign_up_screen.dart`, `otp_log_in_screen.dart`, `verification_screen.dart`,
`forgot_password_screen.dart`, `reset_password_screen.dart`, `maintainance_screen.dart`,
`chart_widget.dart`, `audio_message_widget.dart`.

Marcadores do mapa (só tamanho/imagem): `map_controller.dart`, `location_tracking_controller.dart`,
`out_of_zone_map_screen.dart`.

Idioma: `localization_controller.dart` (idioma inicial = `AppConstants.defaultLanguage`),
`splash_repository.dart` (país predefinido do idioma).

Plataformas: `AndroidManifest.xml` (só `android:label`), `launch_background.xml` (×2),
mipmaps, `notification_icon.png`; iOS `Info.plist` (nomes), `LaunchScreen.storyboard`, AppIcon,
LaunchImage; macOS AppIcon; Web `index.html`, `manifest.json`, ícones e favicon;
`notification_helper.dart` (nome visível do canal; id inalterado).

Removidos: cerca de 50 assets antigos sem referências (ícones de navegação antigos, logótipos e
ilustrações da marca anterior) e a pasta de fontes antiga.

## 5. Ecrãs e comportamento

- **Início**: saudação com o nome real, cartão de disponibilidade Online/Offline grande e com cor
  semântica (usa o mesmo `_onToggle` de antes — lógica inalterada), resumo com saldo da carteira,
  ganhos totais e classificação média vindos de `profileInfo` (sem valores inventados; o modelo não
  tem "ganhos de hoje", pelo que não são mostrados).
- **Pedido de viagem**: tarifa destacada (`AppTypography.money`, `#E65100`), Aceitar em verde com ✓ e
  Recusar com contorno vermelho e ✕, tipo de viagem em badge; temporizador, aceitação e realtime intactos.
- **Navegação inferior**: barra flutuante, item activo com pílula laranja; mantém os mesmos 4 destinos.
- **Autenticação**: logótipo e ilustrações da marca em login, OTP, verificação, recuperação e redefinição.
- **Restantes ecrãs**: herdam paleta, tipografia, campos, botões, cartões, estados vazios e o menu
  lateral preto através do tema centralizado.

## 6. Dependências

Nenhuma dependência nova. `flutter_svg` já existia. Montserrat é incluída localmente (OFL).

## 7. Validação efectivamente executada

| Verificação | Resultado |
|---|---|
| `flutter pub get` | OK |
| `dart format` (page width 120) nos ficheiros novos | OK — os ficheiros legados não foram reformatados para não gerar diffs enormes |
| `flutter analyze` | 12 infos, **as mesmas 12 que existiam antes** do redesign (deprecações em código vendorizado/legado); 0 erros, 0 avisos |
| `flutter test test/design_system_test.dart test/translation_service_test.dart test/idle_time_tracker_test.dart` | 21 testes passam |
| `flutter test test/widget_test.dart` | **Falha — já falhava antes do redesign** (é o teste de contador do template Flutter, sem relação com a app) |
| `flutter build web --release` | OK |
| Referências a assets | Todos os caminhos `assets/...` referidos no código existem; todas as pastas declaradas no `pubspec.yaml` existem |
| Capturas (414×896, tamanho lógico do iPhone XS Max, Chromium/Playwright) | Splash, galeria de componentes (claro/escuro) e ecrãs reais renderizados com `tool/preview/screens_preview.dart` |

As capturas estão em `docs/redesign/screenshots/`. A `07_...` foi tirada antes de o português ser o
idioma predefinido (textos em inglês).

## 8. O que NÃO foi testado

- **Build Android (APK) e iOS**: este ambiente não tem Android SDK nem Xcode. O APK é gerado pelo
  workflow existente apenas na `main`. A correcção anterior do workflow (Java 21) também não foi
  verificada em CI.
- **App real ligada ao backend**: `eboleia.com` está bloqueado neste ambiente. Login, Online/Offline,
  aceitação de viagens, mapa, chat, carteira, levantamentos, notificações push e websockets **não
  foram executados**. Ecrãs que dependem de dados (menu lateral, carteira) aparecem vazios nas capturas
  porque o perfil não carrega sem servidor.
- **Splash nativo** Android 12+/iOS e ícones adaptativos não foram vistos num dispositivo.
- A pré-visualização Web da app completa não arranca aqui porque `main.dart` chama
  `Firebase.initializeApp()` sem opções na Web (comportamento pré-existente); por isso foi criado o
  `screens_preview.dart`, que usa os ecrãs e controladores reais sem Firebase.

## 9. Limitações e notas

- Texto branco sobre `#FF7900` tem contraste ≈ 2,9:1 (abaixo de AA para texto pequeno). Botões usam
  texto 16/600; valores monetários usam `#E65100`. Recomenda-se rever com a marca se for necessário AA estrito.
- O backend pode enviar a sua própria lista de idiomas e traduções do servidor; se o servidor não tiver
  `pt`, os textos vêm do `pt.json` empacotado. O cabeçalho de idioma da API não foi alterado.
- Os ícones legados PNG/SVG foram recoloridos/substituídos pelo script `tool/branding/rebrand_assets.py`;
  ilustrações legadas sem equivalente no kit (ex.: apoio ao cliente) foram apenas convertidas para a
  paleta laranja.
- O nome do pacote Dart `ride_sharing_user_app` e o canal `hexaride` mantêm-se por serem identificadores técnicos.

## 10. Como pré-visualizar

```bash
flutter build web -t tool/preview/design_system_preview.dart -o build/preview --no-web-resources-cdn
flutter build web -t tool/preview/screens_preview.dart -o build/screens --no-web-resources-cdn
```

Abrir `build/preview/index.html` (`#splash`, `#dark`) ou `build/screens/index.html#sign_in`
(também `otp_login`, `sign_up`, `dashboard`, `settings`, `notifications`, `wallet`, `trips`, …; sufixo `-dark`).
