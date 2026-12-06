---
name: flutter-oss-guard
description: Auditor de dependências e arquitetura Flutter do FootPrint. Use antes de adicionar, atualizar ou sugerir qualquer pacote no pubspec.yaml (licença permissiva, manutenção ativa, suporte Android/iOS, sem SDK pago ou lock-in), ao revisar PRs que mexem em pubspec.yaml ou imports entre pacotes, e para verificar que UI, domínio geométrico e camada nativa continuam desacoplados.
---

# Flutter OSS Guard

Dois trabalhos: **(1)** só entra dependência open source, ativa e compatível; **(2)** as fronteiras entre camadas definidas no `AGENTS.md` (seção 2.3) não são violadas.

## 1. Checklist para nova dependência

Rode para **cada** pacote, inclusive `dev_dependencies`. Nenhum item pode ser assumido de memória: verifique na página do pacote no pub.dev e no repositório.

| # | Critério | Como verificar | Bloqueia? |
|---|---|---|---|
| 1 | Licença MIT, BSD-2/3 ou Apache-2.0 (ISC/Zlib com registro) | aba "License" no pub.dev + arquivo `LICENSE` no repositório | Sim |
| 2 | Licenças **transitivas** também permissivas | `flutter pub deps --style=compact` + `pana` ou script `tool/check_licenses.dart` | Sim |
| 3 | Suporta Android **e** iOS | seção "Platforms" no pub.dev; para plugins, pastas `android/` e `ios/` | Sim (se usado no app) |
| 4 | Sem SDK pago, chave de API ou conta em nuvem obrigatória | README e exemplo do pacote | Sim |
| 5 | Sem telemetria/analytics embutido | código-fonte, manifests nativos | Sim |
| 6 | Compatível com Dart 3 / null safety e a versão Flutter do projeto | `environment` do pubspec do pacote | Sim |
| 7 | Manutenção ativa: release ou commit nos últimos ~12 meses, issues respondidas | repositório | Avaliar |
| 8 | Pontuação no pub.dev (pub points, popularidade) razoável | pub.dev | Avaliar |
| 9 | Precisa mesmo? Implementação própria cabe em < ~200 linhas testadas? | bom senso | Avaliar |
| 10 | Impacto no tamanho do app e em permissões nativas | `flutter build apk --analyze-size`, manifests | Avaliar |
| 11 | Pacote fica na camada certa (ver seção 2) | `pubspec.yaml` de destino | Sim |

**Licenças proibidas:** GPL, LGPL, AGPL, SSPL, BUSL, "Commons Clause", sem licença declarada.
**MPL-2.0, EPL, CDDL:** só com ADR em `docs/adr/`.
**Exceções de plataforma** (ARKit, CoreLocation, Google Play Services for AR/Location): só em `footprint_sensors_native`, atrás de interface, registradas em `docs/dependencies.md`.

Se qualquer item bloqueante falhar: **não adicione**. Proponha alternativa ou implementação própria.

### Verificação de licenças

```bash
flutter pub get
flutter pub deps --style=compact          # árvore completa
dart pub global activate pana             # pana (BSD-3) detecta licença de um pacote
dart pub global run pana --no-warning <diretório-do-pacote-no-pub-cache>
```

Para o projeto inteiro, mantenha `tool/check_licenses.dart`: lê `.dart_tool/package_config.json`, abre o `LICENSE` de cada pacote, classifica por texto (MIT, BSD, Apache-2.0, outros) e falha o CI se aparecer licença fora da lista. Revise manualmente os casos "não reconhecido".

### Registro

Toda dependência aprovada entra em `docs/dependencies.md`:

```markdown
| Pacote | Versão | Licença | Camada | Por que | Alternativas avaliadas | Data |
|---|---|---|---|---|---|---|
| vector_math | ^2.1.0 | BSD-3-Clause | footprint_render | matrizes de transformação | implementação própria | 2026-12-04 |
```

Versões: `^` (caret) no pubspec, `pubspec.lock` versionado no app. Atualizações em lote com `dart pub outdated`, uma PR por grupo, testes verdes.

## 2. Fronteiras de arquitetura

### Regras

| Pacote | Pode depender de | Não pode importar |
|---|---|---|
| `footprint_geometry` | só `meta`, `collection` e similares Dart puros | `package:flutter`, `dart:ui`, `dart:io`, qualquer `plot_*` |
| `footprint_sensors` | `footprint_geometry`, Dart puro | `package:flutter`, `dart:ui`, plugins |
| `footprint_export` | `footprint_geometry`, `pdf` | `package:flutter`, plugins, `dart:io` (devolve bytes/string) |
| `footprint_render` | `footprint_geometry`, `flutter` | plugins nativos, `footprint_sensors_native` |
| `footprint_sensors_native` | `footprint_sensors`, `flutter`, Pigeon | `footprint_render`, `apps/*` |
| `apps/mobile` | todos acima | — |

Dentro do app, por feature: `presentation → domain ← data`. Widgets não importam `data/` nem plugins; `domain/` não importa Flutter.

### Verificação automática (CI)

Script `tool/check_boundaries.sh` (ou `.dart`) que falha se encontrar import proibido:

```bash
#!/usr/bin/env bash
set -euo pipefail
fail=0
check() { # pacote, padrão proibido
  if grep -rnE "$2" "packages/$1/lib" ; then
    echo "❌ $1 importa algo proibido: $2"; fail=1
  fi
}
check footprint_geometry "import 'package:(flutter|plot_(sensors|render|export))|import 'dart:(ui|io)'"
check footprint_sensors  "import 'package:flutter|import 'dart:ui'|import 'package:footprint_sensors_native"
check footprint_export   "import 'package:flutter|import 'dart:(ui|io)'"
check footprint_render   "import 'package:footprint_sensors_native"
# domain das features do app não importa Flutter nem data/
if grep -rnE "import 'package:flutter|/data/" apps/mobile/lib/features/*/domain 2>/dev/null; then
  echo "❌ domain de feature com import proibido"; fail=1
fi
exit $fail
```

Complemente com o `pubspec.yaml`: se `footprint_geometry` não declara `flutter`, o import nem resolve. A fronteira mais forte é a do pacote.

## 3. Revisão de PR que mexe em `pubspec.yaml`

1. Listar dependências adicionadas/removidas/atualizadas (`git diff -- '**/pubspec.yaml'`).
2. Para cada adicionada: checklist da seção 1, com links das fontes consultadas.
3. Rodar `tool/check_licenses.dart` e `tool/check_boundaries.sh`.
4. Conferir registro em `docs/dependencies.md`.
5. Relatório:

```markdown
## Auditoria de dependências
| Pacote | Licença (fonte) | Android/iOS | Manutenção | Transitivas | Camada | Veredito |
|---|---|---|---|---|---|---|
| foo | MIT (pub.dev + LICENSE) | ✅/✅ | release 2026-09 | ok | footprint_render | ✅ aprovar |
| bar | GPL-3.0 | — | — | — | — | ❌ bloquear: licença |

Fronteiras: ✅ nenhuma violação  |  Ações: …
```

## Não fazer

- Afirmar licença, plataforma ou data de release sem ter verificado na fonte. Se não conseguir verificar, diga isso no relatório.
- Adicionar pacote "só para teste rápido" sem checklist.
- Aceitar plugin abandonado para ARCore/ARKit só porque é MIT: a camada nativa é própria via Pigeon (ver `sensor-fusion-tracking`).
- Mover lógica de domínio para dentro de widget ou de código nativo para "simplificar".
