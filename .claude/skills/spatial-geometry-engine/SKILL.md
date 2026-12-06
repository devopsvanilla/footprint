---
name: spatial-geometry-engine
description: Motor de geometria 2D do FootPrint (pacote footprint_geometry). Use ao implementar, revisar ou testar cálculo de área (Shoelace), perímetro, fechamento automático de polígonos (snap-to-vertex e distribuição do erro de fechamento), ortogonalização de paredes (Manhattan World, 90°/45°), validação de polígonos (autointerseção, degenerados) e alinhamento de paredes entre cômodos vizinhos.
---

# Spatial Geometry Engine

Pacote `packages/footprint_geometry`. **Dart puro**: sem `package:flutter`, sem `dart:ui`, sem `dart:io`.
Entrada e saída são listas de pontos e objetos imutáveis. Nada de streams de sensor aqui.

## Convenções

- `Vec2(x, y)` em **metros**. `x` = leste/direita, `y` = norte/frente. Imutável, com `+ - * dot cross length normalized`.
- Polígono = lista de vértices **sem** repetir o primeiro no fim.
- Orientação canônica: **CCW** (área com sinal positiva). Normalizar na entrada do pipeline.
- Normal externa de uma aresta CCW com direção `d = (dx, dy)`: `n = (dy, -dx) / |d|`.
- Ângulos em radianos. Normalizar para `(-π, π]`.
- Todas as tolerâncias em `Tolerances` (ver tabela). Nunca escrever número mágico.
- Erros são tipados (`sealed class GeometryFailure`) e retornados num `Result`, não lançados como `Exception` genérica.

### Tolerâncias padrão (ponto de partida — calibrar com dados reais)

| Constante | Valor | Uso |
|---|---|---|
| `epsilon` | 1e-9 | comparações numéricas |
| `mergeDistance` | 0,02 m | fundir vértices quase coincidentes |
| `closureSnap` | 0,30 m | distância máx. último→primeiro para fechar sozinho |
| `orthoSnapAngle` | 8° | desvio máx. para encaixar em 90° |
| `diagonalSnapAngle` | 5° | desvio máx. para encaixar em 45° (se habilitado) |
| `collinearAngle` | 3° | fundir arestas consecutivas quase colineares |
| `maxAreaChangeRatio` | 0,05 | variação máx. de área aceita após ortogonalização |
| `minRoomArea` | 0,5 m² | cômodo mínimo |
| `maxWallThickness` | 0,40 m | gap máx. entre faces para tratar como parede compartilhada |

## Pipeline

```
List<Vec2> bruto
 → dedupe (mergeDistance)          remove consecutivos coincidentes
 → close (closureSnap)             fecha e distribui erro de fechamento
 → normalizeOrientation            força CCW
 → simplify (collinearAngle)       remove vértices colineares
 → validate                        simples? ≥ 3 vértices? área > mínimo?
 → orthogonalize (opcional)        Manhattan
 → validate de novo + checagem de variação de área
 → Polygon refinado
```

Cada etapa é função pura `Result<Polygon, GeometryFailure> f(Polygon, Tolerances)`.

## Algoritmos

### Área — Shoelace com estabilidade numérica

`A = ½ Σ (xᵢ·yᵢ₊₁ − xᵢ₊₁·yᵢ)`. Com coordenadas grandes (ENU longe da origem, UTM) há cancelamento catastrófico.
**Sempre subtrair um ponto de referência** (o primeiro vértice) antes de somar:

```dart
double signedArea(List<Vec2> p) {
  if (p.length < 3) return 0;
  final o = p.first;
  var sum = 0.0;
  for (var i = 1; i < p.length - 1; i++) {
    final a = p[i] - o, b = p[i + 1] - o;
    sum += a.x * b.y - b.x * a.y;
  }
  return sum / 2; // > 0 ⇒ CCW
}
```

Perímetro: soma de `|pᵢ₊₁ − pᵢ|` incluindo a aresta de fechamento.
Centroide de polígono: fórmula padrão ponderada pela área (também com ponto de referência subtraído).

### Fechamento automático

1. Se `|último − primeiro| ≤ closureSnap`: fechar.
2. O erro de fechamento `e = último − primeiro` vem do drift acumulado. **Não** jogue o erro todo no último vértice:
   distribua proporcionalmente ao comprimento acumulado do caminho (regra da bússola / Bowditch, usada em poligonais topográficas):
   `pᵢ' = pᵢ − e · (Lᵢ / L_total)`, onde `Lᵢ` é o comprimento percorrido até `pᵢ`.
3. Remover o vértice final (agora coincide com o primeiro).
4. Se `|e| > closureSnap`: retornar `GeometryFailure.notClosed(gap: |e|)` para a UI pedir ação ao usuário. Nunca fechar à força em silêncio.

Snap-to-vertex durante a captura (UI): se o ponto atual está a ≤ `closureSnap` do primeiro vértice, a UI sugere fechar; a decisão é do usuário.

### Ortogonalização — Manhattan World

Hipótese: a maioria das paredes de um pavimento segue duas direções perpendiculares.

**1. Orientação dominante θ** — média circular ponderada pelo comprimento, no espaço de ângulo ×4 (quatro direções equivalentes):

```
para cada aresta i: αᵢ = atan2(dy, dx), wᵢ = comprimento
θ = atan2(Σ wᵢ·sin 4αᵢ, Σ wᵢ·cos 4αᵢ) / 4
```

Para um pavimento inteiro, calcule θ com as arestas de **todos** os cômodos (orientação compartilhada).

**2. Classificar cada aresta** — desvio `δ` entre `αᵢ − θ` e o múltiplo de 90° mais próximo:
- `|δ| ≤ orthoSnapAngle` → direção encaixada em θ + k·90°.
- senão, se 45° habilitado e desvio até θ + 45° + k·90° ≤ `diagonalSnapAngle` → encaixa na diagonal.
- senão → aresta livre (mantém direção original; paredes curvas/oblíquas).

**3. Reconstruir vértices por interseção de retas** — cada aresta vira a reta que passa pelo **seu ponto médio** com a direção encaixada. Vértice `i` = interseção das retas das arestas `i−1` e `i`.
Isso mantém o polígono fechado por construção.

**4. Tratar arestas consecutivas paralelas** (ambas encaixadas na mesma direção, ex.: degrau pequeno na caminhada):
- se a distância entre as retas < `mergeDistance` × 5 → fundir em uma aresta (média ponderada por comprimento das retas);
- senão → inserir aresta perpendicular curta ligando as duas (é um degrau real na parede).

**5. Validar** — polígono continua simples, CCW, e `|A_novo − A_orig| / A_orig ≤ maxAreaChangeRatio`. Se falhar, devolver o polígono não ortogonalizado e um aviso (`OrthoRejected`).

**Propriedade obrigatória:** `orthogonalize(orthogonalize(p)) == orthogonalize(p)` (idempotência, a menos de epsilon).

### Alinhamento entre cômodos vizinhos

Depois de ortogonalizar com θ compartilhado:

1. Para cada par de arestas de cômodos diferentes: **paralelas**, normais externas **opostas**, distância entre retas ≤ `maxWallThickness`, sobreposição da projeção ≥ 30% da menor → candidatas a parede compartilhada.
2. Registrar `SharedWall(roomA, edgeA, roomB, edgeB, thicknessM)`. Espessura = distância medida, arredondada ao padrão mais próximo configurado (ex.: 0,10 / 0,15 / 0,20 m) se estiver a ≤ 3 cm dele.
3. Alinhar: mover as duas faces simetricamente para que a distância seja a espessura adotada e as faces fiquem exatamente paralelas.
4. Vértices de cômodos diferentes a ≤ `mergeDistance` em uma mesma linha de parede: alinhar a coordenada ao longo da parede (cantos coincidentes).
5. Nunca mover um vértice mais que `maxWallThickness`. Se precisar, não alinhar e registrar aviso.

Lotes (`Lot`) não entram no alinhamento de cômodos e não são ortogonalizados por padrão.

### Predicados e utilitários

- `orientation(a, b, c)` = sinal de `cross(b − a, c − a)` com epsilon.
- Interseção de segmentos: teste de orientação + casos colineares com sobreposição.
- Autointerseção: O(n²) é suficiente (cômodos têm poucas dezenas de vértices). Arestas adjacentes compartilham vértice e não contam.
- Ponto em polígono: ray casting com tratamento de ponto na borda (retornar `onBoundary` separado).
- Polo de inacessibilidade (*polylabel*) para posicionar rótulos em cômodos côncavos — implemente localmente (algoritmo simples, ~100 linhas) em vez de dependência.
- Offset de polígono (espessura de parede): junção em meia-esquadria com limite; acima do limite, chanfro.

## Casos de borda — checklist de testes

Cada função pública precisa de teste para os itens aplicáveis:

- [ ] Retângulo 4×3 (A = 12, P = 14), quadrado, triângulo.
- [ ] Côncavos: L (ex.: 6×4 menos 3×2 → 18 m²), U, T.
- [ ] Mesma forma em CW e CCW.
- [ ] < 3 vértices; todos colineares; duplicados consecutivos; aresta de comprimento zero.
- [ ] Gravata borboleta (autointerseção) → `GeometryFailure.selfIntersecting`.
- [ ] Gap de fechamento logo abaixo e logo acima de `closureSnap`.
- [ ] Ruído gaussiano σ = 2 cm e 5 cm (semente fixa) sobre retângulo e L: ortogonalizado recupera 90° e a área fica plausível (erro médio < 5%; as plantas são demonstrações aproximadas).
- [ ] Rotação arbitrária (ex.: 17°) antes do ruído: θ detectado ≈ 17° (mod 90°).
- [ ] Parede a 45° preservada; lote trapezoidal não ortogonalizado.
- [ ] Degrau pequeno (5 cm) fundido; degrau grande (40 cm) preservado.
- [ ] Translação de +500.000 m: mesma área e perímetro (tolerância 1e-6 m²).
- [ ] Propriedades: invariância a translação/rotação; idempotência da ortogonalização.
- [ ] Dois cômodos lado a lado com gap de 15 cm → `SharedWall` com espessura 0,15.

Valores esperados calculados à mão e escritos no teste, com comentário mostrando a conta.

## Esqueleto de teste

```dart
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

void main() {
  group('signedArea', () {
    test('L-shaped concave room: 6x4 minus 3x2 = 18 m²', () {
      final l = [Vec2(0, 0), Vec2(6, 0), Vec2(6, 2), Vec2(3, 2), Vec2(3, 4), Vec2(0, 4)];
      expect(signedArea(l), closeTo(18, 1e-9));
      expect(signedArea(l.reversed.toList()), closeTo(-18, 1e-9));
    });

    test('is stable for large coordinates', () {
      final base = [Vec2(0, 0), Vec2(4, 0), Vec2(4, 3), Vec2(0, 3)];
      final far = base.map((p) => p + Vec2(500000, 7500000)).toList();
      expect(signedArea(far), closeTo(12, 1e-6));
    });
  });
}
```

## Não fazer

- Importar Flutter, plugins ou sensores neste pacote.
- Corrigir silenciosamente polígono inválido. Sempre retornar falha tipada.
- Arredondar valores no meio do pipeline.
- Forçar 90° em aresta fora da tolerância.
- Adicionar biblioteca de geometria pesada sem passar por `flutter-oss-guard`; as operações acima são pequenas e devem ser próprias e testadas.
