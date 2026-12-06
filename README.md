# FootPrint

App mobile open source (Flutter) para gerar plantas baixas caminhando: o usuário percorre cômodos e terrenos, marca os cantos, nomeia os ambientes e recebe uma planta 2D com área, cotas e exportação em SVG, GeoJSON, DXF e PDF.

Para corretores, imobiliárias e proprietários de imóveis urbanos. As medidas são estimativas e não substituem levantamento técnico com responsável habilitado (ART/RRT).

## Estado

Entrega 1 (sem AR) pronta para teste no celular:

- `apps/mobile` — app Flutter: imóveis, cômodos, captura por trena, por desenho na grade e por caminhada simulada; planta com paredes, cotas e área; dados só no aparelho (SQLite).
- `packages/footprint_geometry` — motor geométrico em Dart puro: área, perímetro, fechamento (Bowditch), ortogonalização Manhattan, offset de paredes, polo de inacessibilidade.
- `packages/footprint_sensors` — interfaces de sensor, simulador e replay de caminhada (Dart puro).
- `packages/footprint_render` — cena vetorial, `CustomPainter` com pan/zoom e grade.

Próximas entregas: caminhada com ARCore/ARKit, exportação (SVG/DXF/PDF), lote externo com GPS (GeoJSON).

## Desenvolvimento

Para preparar a máquina (Ubuntu/Debian/WSL2): `./scripts/install-prereq-dev.sh` ([detalhes](scripts/install-prereq-dev.md)).

```bash
flutter pub get
(cd apps/mobile && dart run build_runner build --delete-conflicting-outputs)
dart format --set-exit-if-changed .
flutter analyze --fatal-infos
./tool/check_boundaries.sh
dart test packages/footprint_geometry
dart test packages/footprint_sensors
(cd packages/footprint_render && flutter test)
(cd apps/mobile && flutter test)
```

Testar no celular: [docs/testar-no-celular.md](docs/testar-no-celular.md).
Diretrizes de arquitetura e contribuição: [AGENTS.md](AGENTS.md).

## Licença

[MIT](LICENSE)
