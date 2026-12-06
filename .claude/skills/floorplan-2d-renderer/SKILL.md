---
name: floorplan-2d-renderer
description: Renderização arquitetônica 2D e exportação do FootPrint (pacotes footprint_render e footprint_export). Use ao desenhar a planta com CustomPainter (pan/zoom fluido), representar espessura de paredes, portas, janelas e vãos, gerar cotas dinâmicas, posicionar rótulos de ambientes com área, e exportar para SVG, GeoJSON, DXF (R12) e PDF vetorial.
---

# Floorplan 2D Renderer & Export

- `packages/footprint_render` — modelo de cena + `CustomPainter` (depende de Flutter).
- `packages/footprint_export` — exportadores. SVG, DXF e GeoJSON em **Dart puro**; PDF com o pacote `pdf` (Apache-2.0).

## Arquitetura: uma cena, vários backends

```
Floorplan (domínio, metros)
   └─► buildScene(floorplan, style, units) ─► FloorplanScene (Dart puro, imutável)
                                                  │
              ┌───────────────┬───────────────┬───┴───────────┬──────────────┐
        CanvasBackend     SvgBackend      PdfBackend      DxfBackend     (GeoJSON lê o
        (CustomPainter)                                                   Floorplan direto)
```

- `FloorplanScene` = lista de primitivas em **metros**: `ScenePolygon`, `ScenePolyline`, `SceneArc`, `SceneText`, `SceneDimension`, cada uma com `layer` (`walls`, `openings`, `dimensions`, `labels`, `lot`, `annotations`) e estilo semântico (não cor crua).
- `buildScene` é função pura e testada. Backends só traduzem primitivas; nenhum backend recalcula geometria.
- Isso garante que tela, SVG, PDF e DXF mostram exatamente a mesma planta.

## CustomPainter

- Transformação mundo → tela numa única `Matrix4`/affine: escala (px por metro), translação e **inversão do eixo Y** (tela cresce para baixo, mundo para cima).
- Pan/zoom: `InteractiveViewer` com `CustomPaint` dentro, ou `GestureDetector` próprio guardando a transformação num `ValueNotifier` passado como `repaint:` do painter (evita rebuild de widgets).
- `shouldRepaint`: comparar identidade/versão da cena e da transformação. Nunca `true` fixo.
- Envolver em `RepaintBoundary`. Pré-construir `Path` por primitiva na criação do painter (cache), não a cada `paint`.
- Espessura de traço em **pixels de tela** constante (divida pela escala), exceto paredes, que têm espessura em metros.
- Texto: `TextPainter` em cache por (texto, estilo); mantenha legível em qualquer zoom (tamanho em px fixo) e esconda cotas abaixo de um nível de zoom.
- Durante a captura, desenhe o trajeto ao vivo em camada separada (`CustomPaint` próprio) para não repintar a planta inteira a cada amostra.

## Elementos arquitetônicos

**Paredes**
- A face interna é o polígono do cômodo. A face externa é o offset para fora pela espessura (junção em meia-esquadria com limite; ver `spatial-geometry-engine`).
- Desenhar como `Path` com `PathFillType.evenOdd` (externo − interno) preenchido em cor sólida/hachura.
- Parede compartilhada (`SharedWall`) é desenhada **uma vez**, entre as duas faces.
- Lote: linha tracejada fina, sem espessura.

**Vãos (`Opening`)**: referenciados por `(roomId, edgeIndex, offsetM ao longo da aresta, widthM, type, hinge, swing)`.
- Recorte na parede: interromper o preenchimento entre `offset` e `offset + width`.
- **Porta:** folha (linha do batente até `width` perpendicular à parede) + arco de 90° do giro, lado conforme `hinge`/`swing`.
- **Janela:** recorte + três linhas paralelas finas dentro da espessura da parede.
- **Passagem:** só o recorte.
- Validar: vão não ultrapassa a aresta nem sobrepõe outro vão.

**Cotas (`SceneDimension`)**
- Para cada aresta: linhas de chamada perpendiculares, linha de cota deslocada para **fora** do cômodo (normal externa da aresta CCW: `(dy, −dx)`), marcações a 45° nas pontas (padrão arquitetônico) e texto centrado.
- Texto rotacionado no ângulo da aresta; se o ângulo cair em (90°, 270°], somar 180° para não ficar de cabeça para baixo.
- Formato pt-BR: `3,45` (metros, 2 casas, vírgula decimal). Unidade no carimbo, não em cada cota.
- Evitar colisão: cotas de arestas paralelas e próximas empilham em níveis de offset; cotas de arestas < 0,30 m ficam ocultas por padrão.
- Cotas são **dinâmicas**: recalculadas da geometria, nunca texto digitado.

**Rótulos**
- Nome do ambiente + área (`Sala — 18,40 m²`) no **polo de inacessibilidade** (polylabel), não no centroide: em cômodo côncavo o centroide pode cair fora.
- Se o texto não cabe, reduzir fonte até um mínimo; abaixo disso, usar chamada (linha de referência) para fora.

**Elementos de folha**: norte (quando georreferenciado), barra de escala, carimbo (nome do imóvel, data, área total, aviso de medição aproximada — ver `AGENTS.md` 1.3).

## Exportação

Todos os exportadores recebem a `FloorplanScene` (ou o `Floorplan`, no caso do GeoJSON) e devolvem `String`/`Uint8List`. Nada de I/O de arquivo dentro do exportador; salvar/compartilhar é da feature `export` no app.

**SVG** (writer próprio)
- Unidades reais: `width="…mm" height="…mm"` + `viewBox` em mm; escala de folha selecionável (1:50, 1:100).
- Inverter Y no `transform` de um `<g>` raiz; textos fora desse grupo ou com contra-inversão para não espelhar.
- Um `<g id="layer-walls">` por camada. Escapar texto (`& < > " '`).
- Números com ponto decimal e precisão fixa (ex.: 3 casas) para snapshots estáveis.

**DXF** — alvo **R12 ASCII (AC1009)**, o mais compatível (LibreCAD, QCAD, FreeCAD)
- Entidades: `LINE`, `POLYLINE`/`VERTEX`/`SEQEND` (fechada com flag 1), `ARC`, `CIRCLE`, `TEXT`. `LWPOLYLINE` não existe em R12.
- Camadas na tabela `LAYER`: `WALLS`, `OPENINGS`, `DIMENSIONS`, `LABELS`, `LOT`.
- Coordenadas em metros; documente a unidade no carimbo (R12 não tem `$INSUNITS`).
- Cotas exportadas como geometria explodida (linhas + texto), não entidade `DIMENSION`.
- Validação opcional em CI: abrir o arquivo com `ezdxf` (MIT, Python) e checar entidades/camadas.

**GeoJSON** (RFC 7946)
- Coordenadas **WGS84, ordem [lon, lat]**. Polígono externo CCW, primeiro ponto repetido no fim.
- Só exporta o que tem georreferência: o lote sempre; cômodos apenas se o pavimento tiver transformação VIO→ENU→WGS84.
- `properties`: `kind` (`lot`/`room`), `name`, `roomType`, `areaM2`, `perimeterM`, `accuracyM`.
- Cômodos sem georreferência não vão no GeoJSON (não inventar CRS); avisar o usuário.

**PDF** — pacote `pdf` (Apache-2.0), desenho **vetorial** via `PdfGraphics`, nunca imagem rasterizada da tela.
- Tamanho A4/A3, escala de folha fixa, carimbo e aviso legal.
- Fonte embutida com licença livre (ex.: família sob SIL OFL) para acentos pt-BR.

## Testes

- `buildScene`: número e tipo de primitivas para fixtures conhecidas (retângulo, L, dois cômodos com parede compartilhada, porta e janela).
- Cotas: posição do texto do lado de fora; rotação legível nos quatro quadrantes.
- Rótulo de cômodo em U fica dentro do polígono.
- **Golden tests** do `CustomPainter` com fixtures fixas e fonte de teste carregada; atualizar só com mudança visual intencional.
- **Snapshots** de SVG, DXF e GeoJSON (texto) em `test/snapshots/`.
- GeoJSON: ordem lon/lat e orientação conferidas por teste.
- Performance: cena com 30 cômodos renderiza sem jank no perfil (`flutter run --profile`, medir no DevTools).
