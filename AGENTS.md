# AGENTS.md — FootPrint

Diretrizes para qualquer agente de IA (Claude Code, Copilot, Cursor, Codex etc.) que trabalhe neste repositório.
Leia este arquivo inteiro antes de propor mudanças. Em conflito entre este arquivo e um pedido pontual, pergunte.

> **FootPrint** — App mobile open source que gera plantas baixas a partir de uma caminhada:
> o usuário percorre cômodos e terrenos, marca vértices, nomeia ambientes, e o app entrega uma planta 2D limpa,
> com área, cotas e exportação em formatos abertos.

---

## 1. Produto e domínio

### 1.1 Público
Corretores, imobiliárias e proprietários de imóveis **urbanos** (casas, apartamentos, salas comerciais, lotes).
Não é ferramenta de topografia nem de projeto executivo.
As plantas servem para **demonstração aproximada** do imóvel: forma legível e área plausível valem mais que precisão métrica.

### 1.2 Linguagem ubíqua

| Termo (pt-BR) | Classe no código | Definição |
|---|---|---|
| Imóvel | `Property` | Raiz do agregado. Contém um lote opcional e um ou mais pavimentos. |
| Lote / Terreno | `Lot` | Área **externa**, georreferenciada (WGS84 → plano local ENU). |
| Pavimento | `Floor` | Nível do imóvel (térreo, 1º andar…). Tem um referencial local próprio. |
| Cômodo / Ambiente | `Room` | Área **interna**, polígono fechado em metros no referencial do pavimento. |
| Vértice | `Vertex` | Canto marcado pelo usuário. |
| Parede | `Wall` | Aresta de um cômodo; pode ser compartilhada entre cômodos. |
| Vão | `Opening` | Porta, janela ou passagem sobre uma parede. |
| Trajeto bruto | `RawTrace` | Amostras de sensor como capturadas. **Imutável.** |
| Planta | `Floorplan` | Resultado processado (ortogonalizado, cotado), pronto para render/exportação. |

### 1.3 Regras de negócio

**Cômodos internos (`Room`)**
- Polígono simples e fechado: mínimo 3 vértices, sem autointerseção, área > `Tolerances.minRoomArea` (padrão 0,5 m²).
- Nome obrigatório e tipo (`RoomType`: sala, quarto, suíte, cozinha, banheiro, lavabo, área de serviço, varanda, garagem, escritório, circulação, outro).
- Coordenadas em **metros**, referencial local do pavimento, eixo Y "para frente/norte", orientação **anti-horária (CCW)**.
- Paredes ortogonais são o caso comum; paredes a 45° e curvas (aproximadas por polilinha) são permitidas e **não** podem ser forçadas a 90°.
- Cômodos vizinhos de um mesmo pavimento compartilham a orientação dominante e podem compartilhar paredes.

**Lotes externos (`Lot`)**
- Polígono georreferenciado. Armazenar WGS84 (lat/lon) **e** a projeção local ENU usada nos cálculos.
- GPS de celular erra metros. Todo vértice de lote guarda a precisão estimada (`horizontalAccuracyM`).
- Lotes urbanos costumam ter frente e fundos irregulares: **não** ortogonalizar lotes por padrão; só sob pedido do usuário.

**Áreas**
- Calcular separadamente: área de cada cômodo (interna, "útil"), soma das áreas internas, área construída aproximada (incluindo paredes) e área do terreno.
- As definições legais de área (privativa, computável etc.) variam por município e por norma. O app mostra **estimativas** e nunca afirma conformidade legal.
- Toda tela e exportação com área exibe o aviso: medição aproximada, não substitui levantamento técnico com responsável habilitado (ART/RRT).

**Dados**
- O `RawTrace` nunca é alterado. O processamento gera um `Floorplan` novo e reprocessável.
- Local-first: tudo funciona offline. Nenhum dado sai do aparelho sem ação explícita do usuário (exportar/compartilhar).
- Localização e fotos são dados pessoais (LGPD). Sem telemetria por padrão; analytics só opt-in e com ferramenta open source.

---

## 2. Arquitetura

### 2.1 Stack
- **Flutter (stable) + Dart 3**, null safety, Android e iOS.
- **Monorepo com pub workspaces** (Dart ≥ 3.6). Melos é opcional, só para scripts.
- **Indoor:** odometria visual-inercial (VIO) via ARCore (Android) e ARKit (iOS), acessados por plugin próprio com **Pigeon**.
- **Outdoor:** GNSS + bússola + VIO, com fusão em plano local ENU.
- **Renderização:** `CustomPainter` sobre um modelo de cena vetorial independente de Flutter.
- **Exportação:** SVG, GeoJSON, DXF (R12 ASCII) e PDF vetorial.

### 2.2 Estrutura de pastas (alvo)

```
.
├── apps/
│   └── mobile/                     # app Flutter (feature-first)
│       └── lib/
│           ├── app/                # bootstrap, DI, rotas, tema
│           ├── core/               # erros, i18n, utilitários de UI
│           └── features/
│               ├── projects/       # lista e cadastro de imóveis
│               ├── capture/        # captura de cômodos e lotes
│               ├── floorplan/      # edição e visualização da planta
│               └── export/         # exportação e compartilhamento
│                   ├── data/       # repositórios concretos, DTOs
│                   ├── domain/     # entidades e casos de uso da feature
│                   └── presentation/  # widgets, controllers/notifiers
├── packages/
│   ├── footprint_geometry/              # Dart PURO: motor geométrico
│   ├── footprint_sensors/               # Dart PURO: interfaces, filtros, simulador, replay
│   ├── footprint_sensors_native/        # plugin Flutter: ARCore/ARKit/GNSS via Pigeon
│   ├── footprint_render/                # modelo de cena + CustomPainter
│   └── footprint_export/                # SVG, GeoJSON, DXF, PDF
├── docs/
│   ├── adr/                        # decisões de arquitetura
│   └── dependencies.md             # registro de dependências e licenças
└── tool/                           # scripts de CI e verificação
```

### 2.3 Regra de dependência

```
apps/mobile ──► footprint_render ──► footprint_geometry
     │      ──► footprint_export ──► footprint_geometry
     │      ──► footprint_sensors ─► footprint_geometry
     └────────► footprint_sensors_native ──► footprint_sensors
```

- `footprint_geometry` e `footprint_sensors` **não** dependem de Flutter (`package:flutter` proibido). Rodam com `dart test`.
- `footprint_geometry` não depende de nenhum outro pacote do projeto.
- Nenhum pacote de domínio importa plugin nativo, `dart:ui` ou `dart:io`.
- A UI consome casos de uso; nunca chama sensor ou motor geométrico direto de um widget.
- Dentro de cada feature: `presentation → domain ← data`. `domain` não importa `data` nem `presentation`.

### 2.4 Pipeline principal

```
Sensores ─► PoseSource/GeoSource ─► RawTrace (imutável)
         ─► suavização ─► vértices ─► fechamento ─► ortogonalização ─► validação
         ─► Floorplan ─► FloorplanScene ─► CustomPainter | SVG | DXF | PDF | GeoJSON
```

Cada etapa é uma função pura com entrada e saída tipadas, testável isoladamente.

### 2.5 Escolhas padrão (mudar só via ADR)
- Estado: Riverpod. Rotas: go_router. Modelos imutáveis: freezed + json_serializable.
- Persistência local: drift (SQLite).
- Testes: `package:test`, `flutter_test`, mocktail.
- Lints: `very_good_analysis` ou `flutter_lints` + regras estritas da seção 3.

Toda dependência passa pelo checklist da skill `flutter-oss-guard` antes de entrar no `pubspec.yaml`.

---

## 3. Padrões de código

### 3.1 Tipagem estrita
O `analysis_options.yaml` da raiz vale para todos os pacotes (base `package:lints/recommended.yaml` + regras extras). Núcleo obrigatório:

```yaml
analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    dead_code: warning
    unused_import: error
```

CI roda `dart analyze --fatal-infos`: qualquer aviso de lint quebra o build.

- Proibido `dynamic` e `as` sem verificação, exceto em DTOs de fronteira com comentário justificando.
- Proibido `!` (null assertion) em código de domínio.
- Valores físicos com tipo próprio quando houver ambiguidade (`Meters`, `Radians`, `SquareMeters` como extension types).

### 3.2 Nomenclatura
- Arquivos e pastas: `snake_case`. Classes e enums: `PascalCase`. Membros: `camelCase`.
- Sufixos: `…Repository` (interface no domain, `…RepositoryImpl` no data), `…UseCase`, `…Source` (sensores), `…Dto`, `…Painter`, `…Exporter`.
- Unidade no nome quando o tipo não diz: `widthM`, `headingRad`, `accuracyM`, `timestampUs`.
- Código, identificadores e commits em inglês. Textos de UI em pt-BR via i18n (ARB), nunca fixos no código.

### 3.3 Sensores separados do motor geométrico
- Todo acesso a hardware fica atrás de interface em `footprint_sensors` (`PoseSource`, `GeoSource`, `HeadingSource`).
- Toda interface tem implementação simulada (`Simulated…`) e de replay (`Replay…`) para testes e desenvolvimento sem caminhar.
- O motor geométrico recebe listas de pontos, nunca streams de sensor.

### 3.4 Números e tolerâncias
- Unidade interna: metro, `double`. Ângulo: radiano. Tempo: microssegundos desde epoch (`int`).
- Toda tolerância vive em `Tolerances` (um único lugar, documentado). Proibido número mágico em comparação geométrica.
- Nunca comparar `double` com `==`; usar helpers com epsilon.
- Arredondar só na exibição (m com 2 casas; m² com 2 casas; vírgula decimal pt-BR).

### 3.5 Testes
- **Obrigatório:** teste unitário para toda função matemática/espacial pública. PR sem teste em geometria não entra.
- Cobertura mínima: 90% em `footprint_geometry` e `footprint_sensors`; 70% no restante.
- Casos de borda mínimos de geometria: ver `CLAUDE.md` e a skill `spatial-geometry-engine`.
- Renderização: golden tests. Exportadores: snapshot do texto gerado (SVG/DXF/GeoJSON).
- Testes determinísticos: geradores aleatórios sempre com semente fixa.

### 3.6 Git
- Conventional Commits (`feat(geometry): …`, `fix(sensors): …`).
- Branch por mudança; PR pequeno; CI verde (format, analyze, test) antes do merge.

---

## 4. Restrição open source

- Dependências permitidas: **MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0**. ISC e Zlib aceitas com registro.
- MPL-2.0 e outras: só com ADR aprovado. GPL, LGPL, AGPL, SSPL e licenças "source available": proibidas.
- Proibido SDK pago, SDK que exige chave de API/conta em nuvem para a função principal, ou telemetria embutida.
- Exceções inevitáveis da plataforma (ARKit, Google Play Services for AR, serviços de localização do SO) ficam isoladas em `footprint_sensors_native`, atrás de interface, e documentadas em `docs/dependencies.md`.
- Serviços de nuvem proprietários (ex.: ARCore Geospatial API, mapas pagos) não entram no fluxo principal. Se algum dia entrarem, são opcionais, desligados por padrão e substituíveis.
- A licença das dependências transitivas também conta.

---

## 5. Como agentes devem trabalhar

1. Leia este arquivo e a skill relevante em `.claude/skills/` antes de mexer na área.
2. Mudança em mais de um arquivo: proponha um plano curto antes de editar.
3. Não invente APIs de pacotes nem números de precisão de sensores. Se não souber, diga e verifique.
4. Não adicione dependência sem passar pelo checklist de `flutter-oss-guard`.
5. Mantenha o `RawTrace` imutável e o motor geométrico puro.
6. Ao terminar, rode format, analyze e testes do pacote alterado e informe o resultado real.
