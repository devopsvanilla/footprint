# FootPrint — app móvel

App Flutter (Android e iOS). Arquitetura e regras: [AGENTS.md](../../AGENTS.md).

```bash
flutter pub get                                         # na raiz do repositório
dart run build_runner build --delete-conflicting-outputs   # gera o código do drift
flutter run                                             # aparelho ou emulador conectado
flutter test
flutter build apk --release --split-per-abi             # APKs para instalar no celular
```

Testar no celular: ver [docs/testar-no-celular.md](../../docs/testar-no-celular.md).
