# Testar o FootPrint no celular Android

Três caminhos, do mais simples ao mais completo. Todos partem do WSL2 com os pré-requisitos instalados (`./scripts/install-prereq-dev.sh`).

## 1. Instalar o APK (sem cabo, sem depuração)

```bash
cd apps/mobile
dart run build_runner build --delete-conflicting-outputs   # só na primeira vez ou após mudar o banco
flutter build apk --release --split-per-abi
ls build/app/outputs/flutter-apk/
```

Use `app-arm64-v8a-release.apk` (celulares dos últimos ~8 anos). Leve o arquivo para o celular como preferir: cabo USB no Windows, Google Drive, e-mail ou mensageiro. Para copiar para a pasta Downloads do Windows:

```bash
cp build/app/outputs/flutter-apk/app-arm64-v8a-release.apk "/mnt/c/Users/<seu-usuário>/Downloads/FootPrint.apk"
```

No celular, abra o arquivo e permita "instalar apps desconhecidos" para o app que abriu o APK (gerenciador de arquivos, Drive etc.).

O APK de release é assinado com a chave de depuração local (padrão do Flutter). Serve para teste; o Play Protect pode mostrar um aviso. Publicar na loja exige chave própria (fora do escopo desta fase).

## 2. Depuração por Wi-Fi (hot reload, logs)

Requer Android 11 ou superior e celular e computador na mesma rede. O WSL desta máquina está em `networkingMode=mirrored`, então o `adb` do WSL enxerga a rede local diretamente.

1. No celular: **Configurações → Sobre o telefone →** toque 7 vezes em **Número da versão** para liberar as Opções do desenvolvedor.
2. **Opções do desenvolvedor → Depuração por Wi-Fi →** ative e toque em **Parear dispositivo com código de pareamento**. Anote IP, porta de pareamento e código.
3. No WSL:

```bash
adb pair <IP>:<PORTA_DE_PAREAMENTO>      # digite o código de 6 dígitos
adb connect <IP>:<PORTA>                 # a porta mostrada na tela principal da Depuração por Wi-Fi (não a de pareamento)
flutter devices                          # o celular deve aparecer
cd apps/mobile
flutter run                              # modo debug, com hot reload (tecla r)
flutter run --release                    # desempenho real
```

O pareamento é feito uma vez; depois basta `adb connect`. A porta muda quando a depuração por Wi-Fi é religada.

## 3. Cabo USB no WSL (usbipd-win)

O WSL não vê USB sozinho. No **PowerShell do Windows como administrador**:

```powershell
winget install usbipd
usbipd list                              # anote o BUSID do celular
usbipd bind --busid <BUSID>
usbipd attach --wsl --busid <BUSID>
```

Ative **Depuração USB** nas Opções do desenvolvedor e aceite a chave RSA no celular. No WSL, `adb devices` deve listar o aparelho; siga com `flutter run`.

## O que testar nesta versão

A Entrega 1 não usa câmera nem AR. Fluxo sugerido:

1. Criar um imóvel.
2. **Medir com trena** um cômodo real: comprimento de cada parede e para que lado vira em cada canto. Conferir o "erro de fechamento" e a área.
3. **Desenhar na grade** uma planta conhecida.
4. **Simular caminhada** com ruído de 5 cm e drift ligado: o processamento deve recuperar os 90°.
5. Abrir a planta: arrastar, pinçar, toque duplo para enquadrar; conferir cotas e rótulo.
6. Fechar e reabrir o app: os dados continuam (banco local).

Problemas: rode `flutter run` (caminho 2 ou 3) e envie o log do terminal.
