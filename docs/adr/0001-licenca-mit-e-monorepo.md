# ADR 0001 — Licença MIT e monorepo com pub workspaces

- **Status:** aceito
- **Data:** 2026-12-04

## Contexto

O FootPrint é open source e precisa de uma licença definida antes do primeiro código.
A arquitetura exige que o motor geométrico e as interfaces de sensores fiquem isolados de Flutter e da camada nativa.

## Decisão

1. O projeto é licenciado sob **MIT** (arquivo `LICENSE`).
2. O código fica num **monorepo com pub workspaces** (Dart ≥ 3.6): um `pubspec.yaml` raiz lista os pacotes, cada pacote declara `resolution: workspace`.
3. O primeiro pacote é `packages/footprint_geometry`, Dart puro, sem dependências de runtime.

## Consequências

- MIT permite uso comercial e redistribuição com a única exigência de manter o aviso de copyright. Não oferece concessão explícita de patentes (diferente da Apache-2.0).
- Todas as dependências continuam restritas a licenças permissivas compatíveis com MIT.
- Fronteiras entre camadas viram fronteiras entre pacotes: um import proibido não resolve. `tool/check_boundaries.sh` cobre os casos restantes no CI.
- Um único `dart pub get` na raiz resolve todos os pacotes, com um só `pubspec.lock`.
