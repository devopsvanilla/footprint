# Registro de dependências

Toda dependência passa pelo checklist da skill `flutter-oss-guard` antes de entrar.
Licenças aceitas: MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0 (ISC/Zlib com registro).

## Pacotes Dart/Flutter

| Pacote | Versão | Licença | Camada | Tipo | Por que | Alternativas avaliadas | Data |
|---|---|---|---|---|---|---|---|
| lints | ^6.1.0 | BSD-3-Clause | workspace, footprint_geometry | dev | regras de lint oficiais do time Dart | very_good_analysis (avaliar quando entrar o app Flutter) | 2026-12-04 |
| test | ^1.30.0 | BSD-3-Clause | footprint_geometry, footprint_sensors | dev | testes unitários em Dart puro (faixa compatível com o `test_api` fixado pelo `flutter_test`) | — (padrão do ecossistema) | 2026-12-05 |
| flutter_lints | ^6.0.0 | BSD-3-Clause | footprint_render, apps/mobile | dev | lints oficiais para código Flutter | very_good_analysis | 2026-12-05 |
| flutter_riverpod | ^3.5.0 | MIT | apps/mobile | runtime | gerenciamento de estado (escolha padrão do AGENTS.md) | provider, bloc | 2026-12-05 |
| go_router | ^18.1.5 | BSD-3-Clause | apps/mobile | runtime | rotas declarativas; publisher flutter.dev | Navigator 2.0 direto | 2026-12-05 |
| drift | ^2.35.4 | MIT | apps/mobile (data) | runtime | persistência local SQLite tipada (escolha padrão do AGENTS.md) | sqflite + SQL manual | 2026-12-05 |
| drift_flutter | ^0.3.1 | MIT | apps/mobile (data) | runtime | abre o banco no caminho certo de cada plataforma e empacota o SQLite (biblioteca `sqlite3`, MIT; SQLite é domínio público) | path_provider + sqlite3 manual | 2026-12-05 |
| intl | any (fixado pelo SDK) | BSD-3-Clause | apps/mobile | runtime | exigido pelo `flutter gen-l10n` | — | 2026-12-05 |
| build_runner | ^2.17.1 | BSD-3-Clause | apps/mobile | dev | geração de código do drift | — | 2026-12-05 |
| drift_dev | ^2.35.3 | MIT | apps/mobile | dev | gerador do drift | — | 2026-12-05 |

Licenças e plataformas conferidas em pub.dev (API de score) em 2026-12-05. SDK do Flutter (`flutter`, `flutter_localizations`, `flutter_test`): BSD-3-Clause.

## Ferramentas de CI

| Ferramenta | Licença | Uso | Data |
|---|---|---|---|
| actions/checkout | MIT | checkout no GitHub Actions | 2026-12-05 |
| subosito/flutter-action | MIT | instalar o Flutter (com Dart) no CI | 2026-12-05 |
| actions/setup-java | MIT | JDK 21 para o build Android no CI | 2026-12-05 |

## Exceções de plataforma

Componentes proprietários inevitáveis, isolados em `footprint_sensors_native` atrás de interface.
Nenhum em uso ainda. Previstos: ARKit e CoreLocation (iOS), Google Play Services for AR e de localização (Android).
