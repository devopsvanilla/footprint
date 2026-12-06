# ADR 0002 — Nome FootPrint e base técnica do app

- **Status:** aceito
- **Data:** 2026-12-05

## Contexto

O nome provisório era PlotWalk. O dono do produto definiu o nome **FootPrint**, com os módulos derivados dele. A primeira entrega do app (captura sem AR, planta e persistência local) exigiu escolhas que o `AGENTS.md` não cobria ou que mudaram no Flutter recente.

## Decisão

1. **Nomes.** App: FootPrint. Pacotes: `footprint_geometry`, `footprint_sensors`, `footprint_sensors_native`, `footprint_render`, `footprint_export`. Pacote Dart do app: `footprint` (`apps/mobile`). Identificador Android/iOS: `guru.devopsvanilla.footprint`.
2. **Material.** O app usa `package:flutter/material.dart`, por decisão do mantenedor. Desde o Flutter 3.47 essa biblioteca está marcada como obsoleta em favor do pacote `material_ui`. Cada import leva `// ignore: deprecated_member_use` (só nessa linha, para não esconder outras obsolescências). Quando o SDK remover a biblioteca, a troca para `material_ui` é mecânica: mudar o import. Pacotes de renderização usam só `package:flutter/widgets.dart`.
3. **Modelos imutáveis sem freezed, por enquanto.** As entidades atuais são poucas e pequenas; classes `final` escritas à mão evitam um segundo gerador de código. freezed + json_serializable entram quando houver serialização para exportação ou entidades maiores.
4. **Persistência:** drift (SQLite) com `drift_flutter`, como previsto. Vértices de cômodo ficam numa coluna JSON (`[[x, y], ...]`, precisão de 0,1 mm).
5. **i18n:** ARB com `flutter gen-l10n`, só pt-BR nesta fase. Arquivos gerados em `lib/core/l10n/generated/` são versionados.

## Consequências

- O código gerado do drift (`*.g.dart`) não é versionado; CI e desenvolvedores rodam `build_runner`.
- Trocar o identificador `guru.devopsvanilla.footprint` depois de publicar nas lojas não é possível sem criar um app novo.
