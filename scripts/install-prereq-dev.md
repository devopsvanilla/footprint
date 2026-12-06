# install-prereq-dev.sh

Prepara uma máquina Ubuntu/Debian (inclusive WSL2) para desenvolver o FootPrint.
O script verifica o que falta, mostra o plano, instala ou atualiza só o que você aprovar, configura as ferramentas e testa tudo no final.

```bash
./scripts/install-prereq-dev.sh            # interativo (recomendado na primeira vez)
./scripts/install-prereq-dev.sh --dry-run  # só mostra o que faria
```

## Requisitos

- Ubuntu ou Debian com `apt-get` (testado em Ubuntu 26.04 no WSL2).
- Usuário comum com `sudo`. Não rode como root: Flutter e configurações iriam para `/root`.
  Se o sudo estiver configurado sem senha (`NOPASSWD`), o script detecta com `sudo -n true` e não pede senha.
- Internet e cerca de 10 GB livres no `$HOME` (Flutter + Android SDK).

## Etapas

| # | Etapa | O que faz |
|---|---|---|
| 1 | **Pré-flight** | Confere sistema, WSL, arquitetura, sudo, internet e espaço em disco. Oferece `apt-get update`. Para cada componente, compara a versão instalada com a mais recente e mostra a tabela **Componente / Situação atual / Ação**. |
| 2 | **Escolha** | `[a]` automático (processa todos os pendentes), `[u]` um a um (confirma cada item) ou `[s]` sair sem alterar nada. |
| 3 | **Instalação/atualização** | Executa só os itens escolhidos. Uma falha não interrompe os demais. |
| 4 | **Configuração** | Faz as perguntas de configuração de cada ferramenta (ver abaixo). |
| 5 | **Testes** | Roda cada ferramenta, mostra ✔/⚠/✘, executa `flutter doctor` e, se você aceitar, valida o projeto (`flutter pub get`, `build_runner`, `analyze`, fronteiras e testes de todos os pacotes e do app). |
| 6 | **Resumo** | Resultado por componente, contagem de testes e caminho do log. Código de saída ≠ 0 se algo obrigatório falhar. |

## Componentes

| ID | Componente | Como instala | Como atualiza | Obrigatório? |
|---|---|---|---|---|
| `apt_base` | ca-certificates, **curl**, git, **jq**, unzip, xz-utils, zip, gnupg, python3, libglu1-mesa | `apt-get install` | `apt-get install` (versão do repositório) | Sim |
| `apt_quality` | shellcheck, lcov (relatório de cobertura), ripgrep | `apt-get install` | idem | Não |
| `gh` | **GitHub CLI** | repositório oficial `cli.github.com/packages` (adicionado se faltar) | `apt-get install gh` | Sim |
| `jdk` | OpenJDK 21 headless (build Android/Gradle) | `apt-get install` | idem | Sim |
| `flutter` | Flutter SDK (canal stable) **com o Dart SDK embutido** + artefatos Android (`flutter precache --android`) | `git clone -b stable` em `$FLUTTER_HOME` | `flutter upgrade` | Sim |
| `android` | Android SDK: cmdline-tools, platform-tools (adb), **platform** e **build-tools** estáveis mais recentes | zip oficial do Google em `$ANDROID_HOME` + `sdkmanager` | `sdkmanager --update` | Sim |
| `android_emulator` | Emulador + imagem x86_64 com Google Play (necessária para ARCore) + AVD `footprint_api<N>` | `sdkmanager` + `avdmanager` | `sdkmanager --update` | Não (exige `/dev/kvm`) |
| `dart_tools` | `coverage` (gera lcov dos testes Dart) | `dart pub global activate` | idem | Não |
| `claude` | Claude Code CLI | instalador oficial `claude.ai/install.sh` | `claude update` | Não |
| `copilot` | GitHub Copilot CLI | instalador oficial `gh.io/copilot-install` | `copilot update` | Não |
| `boost` | **JFrog Boost** | instalador oficial `boost.jfrog.com/install.sh` | mesmo instalador (baixa a release mais recente) | Sim |
| `vscode` | Extensões: Dart, Flutter, Claude Code, GitHub Copilot Chat, ShellCheck, YAML, GitHub Actions | `code --install-extension` | o próprio VS Code | Não |
| `ezdxf` | Validação de arquivos DXF exportados (ver skill `floorplan-2d-renderer`) | `pipx install` | `pipx upgrade` | Não |

Componentes "não obrigatórios" geram aviso, não falha, no teste final.

**O que o desenvolvimento do app usa, e de onde vem:**

- **Dart:** vem dentro do Flutter (`$FLUTTER_HOME/bin/dart`). Não instale um Dart separado: dois SDKs no PATH causam conflito de versão.
- **Versões Android:** o script lê o repositório oficial e escolhe a platform e as build-tools estáveis mais recentes, ignorando beta, rc e canary. Para fixar outras versões, use as variáveis `ANDROID_PLATFORM`, `ANDROID_BUILD_TOOLS` e `ANDROID_SYSIMG` (formato do `sdkmanager`, ex.: `platforms;android-36`).
- **NDK e CMake:** não são pré-instalados. No primeiro `flutter build apk`, o Gradle baixa a versão exata que o Flutter exige (`flutter.ndkVersion`), desde que as licenças estejam aceitas.
- **Gradle:** vem pelo wrapper de cada projeto.
- **iOS (Xcode e CocoaPods):** só existe em macOS e fica fora deste script.

Fontes de "versão mais recente" usadas no pré-flight: índice do apt, `releases_linux.json` do Flutter, repositório do Android SDK, registry do npm (Claude Code e Copilot CLI), releases do GitHub (`jfrog/boost`), pub.dev (`coverage`) e PyPI (`ezdxf`). Sem internet ou sem `python3`, a situação aparece como "verificar/atualizar".

## Perguntas de configuração

| Ferramenta | Pergunta | Efeito |
|---|---|---|
| Shell | Gravar bloco de variáveis? | Bloco `# >>> footprint-dev >>>` em `~/.bashrc` (e `~/.zshrc`, se existir) com `FLUTTER_HOME`, `ANDROID_HOME` e PATH. Substituído a cada execução, sem duplicar. |
| git | `user.name` / `user.email` | Só pergunta se vazios, ou se você quiser alterar. |
| git | Branch padrão `main`? | `init.defaultBranch main` |
| git (WSL) | `core.autocrlf=input`? | Evita CRLF vindo do Windows. |
| gh | Autenticar agora? | `gh auth login` (interativo) |
| gh | Usar gh como credencial do git? | `gh auth setup-git` |
| Flutter | Desativar analytics? (padrão: sim) | `flutter config --no-analytics` e `dart --disable-analytics` |
| Flutter | Desativar web e desktop? | O projeto só mira Android e iOS. |
| Flutter | Fixar o JDK detectado? | `flutter config --jdk-dir <JDK>` (evita o Gradle pegar outro Java) |
| Flutter | Revisar licenças do Android? | `flutter doctor --android-licenses` |
| Boost | Aceita os termos? | Ver seção abaixo. |
| Boost | Integrar ao Claude Code? / ao GitHub Copilot? | `boost init --claude --copilot` |
| Boost | Desativar telemetria? (padrão: sim) | adiciona `--no-telemetry` |
| Projeto | Rodar `flutter pub get` e `build_runner`? | Baixa as dependências do workspace e gera o código do banco (drift). |

Claude Code e Copilot CLI: o login é feito na própria ferramenta (`claude` → `/login`, `copilot` → `/login`). O script só lembra.

## JFrog Boost: termos e integração

- O Boost comprime a saída de comandos e de ferramentas MCP para os agentes de IA. É gratuito e não exige conta.
- Exige aceitar o [JFrog Online Preview Agreement](https://boost.jfrog.com/preview-agreement/) e o Privacy Notice. O instalador oficial já roda `boost init --accept-terms`, por isso **o script pede seu consentimento antes de instalar**. Se você recusar, o Boost é ignorado.
- `--claude` instala hooks e `BOOST.md` para o Claude Code. Valem para a CLI e para a extensão do VS Code.
- `--copilot` instala hooks de usuário em `~/.copilot/hooks`. Valem para o GitHub Copilot (agente do VS Code e Copilot CLI) e não exigem commit no repositório.
- No WSL, instale e rode `boost init` **dentro da distro**. Os hooks ficam no home do Linux; um agente rodando no Windows não os vê.
- Reinicie o VS Code depois da configuração.
- O Boost grava metadados de sessão em `.boost/` dentro do projeto. A pasta está no `.gitignore`.

## Opções

| Opção | Efeito |
|---|---|
| `-y`, `--auto` | Processa todos os pendentes sem perguntar item a item. As perguntas de configuração continuam, salvo `--no-config`. |
| `-n`, `--dry-run` | Mostra os comandos sem executar nada (nem `apt-get update`). |
| `--only a,b` | Limita aos componentes informados. Ex.: `--only flutter,android`. |
| `--list` | Lista os IDs dos componentes. |
| `--no-config` | Pula a configuração. |
| `--no-test` | Pula os testes. |
| `--accept-boost-terms` | Aceita os termos do Boost sem perguntar (uso não interativo). |

Variáveis de ambiente: `FLUTTER_HOME` (padrão `~/development/flutter`) e `ANDROID_HOME` (padrão `~/Android/Sdk`).

Sem terminal interativo (CI), use `--auto --no-config` e, se quiser o Boost, `--accept-boost-terms`.

## Log

Cada execução grava um log em `~/.local/state/footprint/install-prereq-dev-AAAAMMDD-HHMMSS.log`, com os comandos executados e os resultados dos testes.

## WSL2

- **iOS:** build e simulador exigem macOS. `flutter doctor` sempre mostrará Xcode ausente.
- **Aparelho Android por USB:** use o [usbipd-win](https://github.com/dorssel/usbipd-win) (MIT) para encaminhar o USB ao WSL, ou depure por Wi-Fi (`adb pair` / `adb connect`, Android 11+).
- **Emulador Android:** o componente `android_emulator` só roda se existir `/dev/kvm` (virtualização aninhada ativa). Sem permissão no dispositivo, o script oferece incluir você no grupo `kvm`. A janela abre via WSLg: `emulator -avd footprint_api<N>`. Alternativa mais leve: emulador no Windows e `adb connect` a partir do WSL.
- **ARCore no emulador:** use a imagem com Play Store (o script já escolhe essa) e instale o "Google Play Services for AR" pela Play Store do emulador. A precisão não se compara à de um aparelho real.
- **ARCore/ARKit:** precisam de aparelho físico. No dia a dia, use o simulador de caminhada de `footprint_sensors` (`--dart-define=SENSORS=simulated`).

## Segurança

- Instaladores de terceiros (Claude Code, Copilot CLI, Boost) são baixados de URLs oficiais para um arquivo temporário e executados com `bash`. Nada é passado direto de `curl` para o shell.
- O repositório do GitHub CLI é adicionado com a chave oficial em `/etc/apt/keyrings`.
- O script não grava tokens. Autenticações (`gh auth login`, `/login`) acontecem nas próprias ferramentas.

## Manutenção

- Para adicionar um componente:
  1. Inclua o ID em `ALL_COMPONENTS` e o nome em `NAME`.
  2. Crie `st_<id>`, que define o estado com `set_state`.
  3. Crie `apply_<id>`, que retorna 0 (ok), 1 (falha) ou 2 (ignorado).
  4. Adicione o teste em `run_tests`.
- Ferramentas novas seguem a restrição open source do `AGENTS.md` e entram em `docs/dependencies.md` quando forem dependência do projeto.
- Rode `shellcheck scripts/install-prereq-dev.sh` após alterar o script. O próprio script faz isso no teste final.
