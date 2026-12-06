---
name: sensor-fusion-tracking
description: Abstração e fusão de sensores do FootPrint (pacotes footprint_sensors e footprint_sensors_native). Use ao integrar ARCore/ARKit (VIO indoor), GNSS e bússola para lotes externos, transição e ancoragem entre referencial VIO e geográfico, filtros de ruído (média móvel, mediana, Kalman), marcação de vértices por raycast, e ao criar simuladores ou replays de caminhada para testar sem andar fisicamente.
---

# Sensor Fusion & Tracking

Dois pacotes:

- `packages/footprint_sensors` — **Dart puro**. Interfaces, modelos de amostra, filtros, fusão, simulador, gravação/replay.
- `packages/footprint_sensors_native` — plugin Flutter. Fala com ARCore, ARKit e serviços de localização via **Pigeon** (código gerado tipado). Só traduz; não tem lógica de fusão.

O domínio e a UI dependem só das interfaces de `footprint_sensors`.

## Contratos

```dart
enum TrackingState { tracking, limited, notTracking }

final class PoseSample {
  const PoseSample({
    required this.timestampUs,
    required this.position,      // Vec3 em metros, referencial VIO, Y para cima (gravidade)
    required this.yawRad,        // rotação em torno da vertical
    required this.state,
  });
  // ...
}

final class GeoFix {
  const GeoFix({
    required this.timestampUs,
    required this.latDeg,
    required this.lonDeg,
    required this.horizontalAccuracyM, // 1σ reportado pelo SO
    this.altitudeM,
  });
}

final class FloorHit {               // resultado de raycast no plano do chão/parede
  const FloorHit({required this.timestampUs, required this.point, required this.confidence});
}

abstract interface class PoseSource    { Stream<PoseSample> get poses; Future<void> start(); Future<void> stop(); }
abstract interface class GeoSource     { Stream<GeoFix> get fixes; Future<void> start(); Future<void> stop(); }
abstract interface class HeadingSource { Stream<HeadingSample> get headings; /* graus magnéticos + precisão */ }
abstract interface class HitTestSource { Future<FloorHit?> hitTestScreenCenter(); }
```

Regras:
- Timestamps monotônicos em microssegundos, do mesmo relógio para todas as fontes da sessão.
- Projeção para 2D: VIO tem Y para cima; o plano do chão é (X, Z). Converta para `Vec2` **num único lugar** (`VioToPlane`) e teste o sinal (no ARKit a câmera olha para −Z).
- Amostra com `state != tracking` é marcada, não descartada em silêncio. A UI avisa o usuário.

## Indoor — VIO (ARCore / ARKit)

- Configurar sessão alinhada à gravidade (ARKit `worldAlignment = .gravity`; ARCore já é alinhado à gravidade) com detecção de planos horizontais e verticais.
- **Marcação de vértice — preferir raycast:** o usuário aponta a mira do centro da tela para o canto onde chão encontra as paredes e toca "marcar". O ponto vem do `hitTest`/`raycast` no plano do chão. É mais preciso que a posição do aparelho, que nunca está encostada no canto.
- **Alternativa — caminhada:** o usuário encosta numa parede e caminha; o trajeto (posição do aparelho) gera arestas com offset conhecido (distância corpo→parede configurável). Usar quando não houver plano detectado.
- Drift de VIO cresce com a distância e varia por aparelho e ambiente (pouca textura, pouca luz, espelhos). **Não fixe número de precisão no código nem na UI** sem medição própria; registre medições em `docs/`.
- Relocalização: ao voltar a `tracking`, a posição pode saltar. Detecte salto > 0,5 m em < 100 ms e segmente o trajeto.
- Um pavimento = uma sessão AR sempre que possível (mesmo referencial para todos os cômodos). Se a sessão cair, peça para o usuário remarcar um vértice já conhecido para reancorar.

## Outdoor — lotes

GPS de celular tem erro de metros; bom para georreferenciar, ruim para medir aresta de 8 m. Estratégia:

1. **Georreferência por GNSS com média estática:** em cada vértice, o usuário para por N segundos (padrão 10 s). Combine as fixes por média ponderada `w = 1/σ²`, descarte outliers (> 2,5σ da mediana) e guarde a precisão resultante.
2. **Geometria por VIO quando possível:** ARCore/ARKit também funcionam ao ar livre. As arestas do lote vêm do VIO; o GNSS só posiciona e orienta o polígono no mapa.
3. **Ancoragem VIO → ENU:** com pares (posição VIO 2D, posição ENU) ao longo da caminhada, resolva a transformação rígida 2D (rotação + translação, **escala fixa = 1**) por mínimos quadrados (Procrustes/Kabsch 2D) ponderada por `1/σ²`. Bússola entra só como estimativa inicial de rotação: é afetada por metal e carros.
4. **Sem VIO (aparelho sem suporte):** usar só GNSS com média estática e mostrar a incerteza por vértice na planta.

Conversão WGS84 → ENU local (lote urbano, distâncias < 1–2 km), origem `(φ₀, λ₀)` no primeiro vértice:

```
R = 6378137.0                         // raio equatorial WGS84
x_east  = R · Δλ · cos φ₀
y_north = R · Δφ
```

(Δ em radianos). Para áreas maiores, trocar por ECEF→ENU completo. Implementação própria, testada nos dois sentidos (ida e volta < 1 mm).

Não usar ARCore Geospatial API nem outro serviço que exija chave/conta no fluxo principal (ver restrição open source no `AGENTS.md`).

## Filtros

Todos em `footprint_sensors/lib/src/filters/`, puros e testados com sinal sintético conhecido.

- **Mediana deslizante** (janela 5): remove picos isolados antes de qualquer média.
- **Média móvel** (janela por tempo, não por contagem — taxas de amostragem variam).
- **Kalman 2D de velocidade constante** para suavizar trajeto de caminhada:
  - estado `[x, y, vx, vy]`; `F` com `dt`; ruído de processo `q` (aceleração de caminhada); medição `H = [I 0]`, `R = σ²·I` do sensor.
  - predição: `x = F·x`, `P = F·P·Fᵀ + Q`
  - atualização: `K = P·Hᵀ·(H·P·Hᵀ + R)⁻¹`, `x = x + K·(z − H·x)`, `P = (I − K·H)·P`
  - matrizes 4×4 pequenas: implementar à mão ou com `vector_math` (BSD-3).
- **Filtro complementar** para heading (giroscópio + bússola), se necessário.
- Suavização roda **sobre cópia** do `RawTrace`; o bruto nunca é alterado.

## Simulador e replay (teste sem andar)

**`SimulatedWalkPoseSource`** — gera poses a partir de um roteiro:

```dart
SimulatedWalkPoseSource(
  route: [Vec2(0, 0), Vec2(4, 0), Vec2(4, 3), Vec2(0, 3), Vec2(0, 0)],
  speedMps: 1.0,
  sampleRateHz: 30,
  noiseSigmaM: 0.02,          // ruído gaussiano por amostra
  driftPerMeter: 0.01,        // drift acumulado proporcional à distância
  headingBiasRad: 0.0,
  dropouts: [Dropout(atS: 6.0, durationS: 1.5)],   // simula perda de tracking
  seed: 42,                   // determinístico
);
```

Gere também `SimulatedGeoSource` (precisão configurável, saltos de multipath) e `SimulatedHitTestSource`.

**Gravação/replay:** `SessionRecorder` grava todas as fontes num arquivo JSON Lines (`.footprint.jsonl`), uma amostra por linha com `type`, `timestampUs` e payload. `ReplayPoseSource`/`ReplayGeoSource` reproduzem com velocidade ajustável. Sessões reais anonimizadas (sem lat/lon real: aplicar deslocamento fixo) viram fixtures em `test/fixtures/`.

Use o simulador em: testes unitários de filtros e fusão, testes de integração do pipeline completo, e no app em modo debug (`--dart-define=SENSORS=simulated`), que é o único jeito de rodar o fluxo no WSL/emulador.

## Plugin nativo (`footprint_sensors_native`)

- API definida em `pigeons/sensors_api.dart` (Pigeon, BSD-3). Streams via `EventChannel`.
- Android: ARCore SDK (Apache-2.0) + Fused Location ou `LocationManager`. iOS: ARKit + CoreLocation (frameworks do sistema — exceção de plataforma documentada).
- Verificar suporte do aparelho a ARCore/ARKit em runtime e cair para modo sem VIO.
- Permissões: câmera e localização, pedidas no momento de uso, com texto explicando o motivo.
- Ciclo de vida: pausar sessão AR em `paused`, retomar em `resumed`; liberar câmera ao sair da captura.
- O lado nativo não filtra nem funde dados; só entrega amostras com timestamp.

## Checklist de testes

- [ ] `VioToPlane`: sinais dos eixos e yaw conferidos com pose conhecida.
- [ ] Média ponderada de GNSS com outlier injetado.
- [ ] WGS84 ↔ ENU ida e volta; distância de 100 m norte e 100 m leste em latitude −23,5°.
- [ ] Procrustes 2D recupera rotação e translação conhecidas com ruído.
- [ ] Kalman: com ruído σ = 5 cm, erro RMS do suavizado < erro RMS do bruto.
- [ ] Simulador determinístico: mesma semente → mesma sequência.
- [ ] Salto de relocalização detectado e trajeto segmentado.
- [ ] Amostras com `TrackingState.limited` sinalizadas no resultado.
