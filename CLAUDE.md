# CLAUDE.md

@AGENTS.md

Instruções específicas para Claude Code (CLI e extensão VS Code). As regras do `AGENTS.md` valem integralmente.

## Skills do projeto

Carregue a skill antes de trabalhar na área correspondente:

| Área | Skill |
|---|---|
| Área, fechamento, ortogonalização, alinhamento de cômodos | `spatial-geometry-engine` |
| ARCore/ARKit, GPS, bússola, filtros, simulador de caminhada | `sensor-fusion-tracking` |
| `CustomPainter`, paredes, vãos, cotas, SVG/DXF/GeoJSON/PDF | `floorplan-2d-renderer` |
| Novas dependências, licenças, fronteiras entre camadas | `flutter-oss-guard` |

## Comandos

Ambiente: `./scripts/install-prereq-dev.sh` instala, configura e testa os pré-requisitos (ver `scripts/install-prereq-dev.md`).

> Rodar na raiz, salvo indicação. Existem hoje `footprint_geometry`, `footprint_sensors`, `footprint_render` e `apps/mobile`. `footprint_sensors_native` e `footprint_export` chegam nas Entregas 2 e 3. Depois de `flutter pub get`, gere o código do drift: `(cd apps/mobile && dart run build_runner build --delete-conflicting-outputs)`. Testar no celular: `docs/testar-no-celular.md`.

```bash
# Dependências (pub workspace resolve todos os pacotes)
flutter pub get

# Formatação e lint
dart format --set-exit-if-changed .
flutter analyze --fatal-infos

# Testes — pacotes Dart puros (rápidos, sem Flutter)
dart test packages/footprint_geometry
dart test packages/footprint_sensors
dart test packages/footprint_export

# Testes — pacotes Flutter e app
(cd packages/footprint_render && flutter test)
(cd apps/mobile && flutter test)

# Um teste específico
dart test packages/footprint_geometry/test/area_test.dart -n "concave"

# Cobertura
(cd packages/footprint_geometry && dart test --coverage=coverage && dart pub global run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib)

# Golden tests (atualizar só quando a mudança visual for intencional)
(cd packages/footprint_render && flutter test --update-goldens)

# Builds
(cd apps/mobile && flutter build apk --debug)
(cd apps/mobile && flutter build ios --debug --no-codesign)   # só em macOS

# Regenerar código (freezed, json_serializable, drift, pigeon)
dart run build_runner build --delete-conflicting-outputs
(cd packages/footprint_sensors_native && dart run pigeon --input pigeons/sensors_api.dart)

# Auditoria de dependências
flutter pub deps --style=compact
dart pub outdated
```

Ambiente de desenvolvimento atual: Linux/WSL2. Build iOS exige macOS; não tente rodar aqui. ARCore/ARKit exigem aparelho físico: no WSL, use o simulador de caminhada de `footprint_sensors`.

## Validação geométrica obrigatória

Toda mudança em `footprint_geometry` (ou em código que calcule distância, área ou ângulo) precisa de testes cobrindo **no mínimo**:

1. **Polígono convexo simples** — retângulo 4 × 3 m → área 12 m², perímetro 14 m.
2. **Polígono côncavo** — em L e em U; área conferida à mão no teste.
3. **Orientação** — mesma forma em CW e CCW: área absoluta igual; saída normalizada para CCW.
4. **Fechamento automático** — último ponto a menos de `Tolerances.closureSnap` do primeiro fecha; acima disso, não fecha e retorna erro tipado.
5. **Ruído de sensor** — retângulo, L e U com ruído gaussiano nos cantos (σ = 2 cm e 5 cm, 20 sementes fixas) → ortogonalização recupera 90° exatos, mantém o número de paredes e a orientação, e a área fica plausível: variação < 5% contra a entrada ruidosa e erro médio < 5% contra a área real. As plantas são demonstrações aproximadas; precisão de área não é meta.
6. **Degenerados** — < 3 vértices, vértices duplicados consecutivos, pontos colineares, aresta de comprimento zero.
7. **Autointerseção** — "gravata borboleta" é rejeitada com erro tipado, nunca com área silenciosamente errada.
8. **Paredes não ortogonais** — parede a 45° e lote trapezoidal **não** são forçados a 90°.
9. **Coordenadas grandes** — mesmo polígono deslocado em +500.000 m dá a mesma área (estabilidade numérica).
10. **Invariantes** — propriedade: transladar/rotacionar não muda área nem perímetro; ortogonalizar duas vezes = ortogonalizar uma vez.

Se um caso não se aplica, diga por quê no PR.

## Fluxo de trabalho

- **Plano antes de editar.** Se a mudança toca mais de um arquivo, apresente primeiro um plano curto (arquivos, o que muda em cada um, como testar) e espere aprovação. Uma mudança pontual em um arquivo pode seguir direto.
- **Incremental.** Um passo por vez: tipo/interface → teste falhando → implementação → refatoração. Não misture refatoração com feature no mesmo commit.
- **Teste primeiro na geometria.** Escreva o teste com o valor esperado calculado à mão antes da implementação.
- **Verifique o que afirma.** Ao final, rode format, analyze e os testes dos pacotes alterados. Reporte a saída real, inclusive falhas.
- **Dependências.** Antes de sugerir pacote novo, rode o checklist da skill `flutter-oss-guard` e registre em `docs/dependencies.md`.
- **Decisões de arquitetura** (trocar gerenciador de estado, banco, formato de arquivo, estratégia de sensor) viram ADR em `docs/adr/NNNN-titulo.md`.
- **Não faça commit nem push** sem pedido explícito.
