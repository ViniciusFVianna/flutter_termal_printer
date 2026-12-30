# Flutter Thermal Printer 🖨️

Aplicativo de diagnóstico e impressão em impressoras térmicas ESC/POS por Bluetooth clássico. Atualmente, o fluxo é voltado à impressora SP120A BPI e permite listar dispositivos pareados, conectar, enviar comandos de impressão e consultar respostas da impressora.

## 📌 Sobre o Projeto

O projeto demonstra a comunicação entre uma interface Flutter e a API Bluetooth nativa do Android. A interface monta comandos ESC/POS em Dart e os envia ao dispositivo conectado por meio de um canal de plataforma.

## ✨ Funcionalidades

- [x] Listagem de dispositivos Bluetooth pareados e seleção da impressora.
- [x] Conexão e desconexão Bluetooth clássico usando o perfil serial SPP.
- [x] Solicitação das permissões Bluetooth necessárias no Android e orientação para abrir as configurações quando forem bloqueadas permanentemente.
- [x] Impressão de dois recibos de exemplo em ESC/POS.
- [ ] Ação de teste de réguas para 32 e 48 colunas disponível na tela, mas ainda sem comandos de impressão implementados.
- [x] Montagem de comandos ESC/POS para inicialização, página de códigos, alinhamento, negrito, texto, divisores e avanço de papel.
- [x] Método nativo para consultar respostas da impressora com comandos de status ESC/POS.
- [x] Exibição de logs copiáveis na interface.

## 🏗️ Arquitetura

```text
lib/main.dart
└── PrinterDiagPage
    ├── bt_permission_helper.dart
    │   └── Verifica e solicita permissões Bluetooth no Android
    ├── bt_printer_service.dart
    │   └── Encapsula chamadas do MethodChannel e os dados do dispositivo
    └── esc_pos_builder.dart
        └── Monta os bytes ESC/POS enviados à impressora

MethodChannel
└── android/.../MainActivity.kt
    ├── Lista dispositivos pareados
    ├── Abre/fecha conexão Bluetooth RFCOMM (SPP)
    ├── Consulta respostas da impressora
    └── Envia bytes ESC/POS em blocos
```

O canal `br.com.vinicius_vianna.flutter_termal_printer/bluetooth` conecta a camada Dart à implementação Kotlin. O serviço `BtPrinterService` expõe as operações `getPairedDevices`, `connect`, `probePrinter`, `writeBytes` e `disconnect`. A `MainActivity` executa as operações Bluetooth no Android e retorna resultados ou erros pelo canal.

## 🛠️ Tecnologias e Ferramentas

- **Linguagem:** Dart e Kotlin
- **Framework:** [Flutter](https://flutter.dev/)
- **Interface:** `material_ui`
- **Permissões:** `permission_handler`
- **Protocolo de impressão:** ESC/POS
- **Conexão:** Bluetooth clássico RFCOMM/SPP no Android

## ⚙️ Como executar

### Pré-requisitos

- Flutter SDK compatível com a versão do Dart declarada em `pubspec.yaml`.
- Dispositivo Android com Bluetooth.
- Impressora térmica Bluetooth compatível com o perfil SPP e comandos ESC/POS.
- Impressora previamente pareada nas configurações Bluetooth do Android.

### Instalação

1. Clone o repositório:
   ```bash
   git clone https://github.com/ViniciusFVianna/flutter_termal_printer.git
   cd flutter_termal_printer
   ```
2. Instale as dependências:
   ```bash
   flutter pub get
   ```
3. Conecte um dispositivo Android e execute:
   ```bash
   flutter run
   ```

### Uso

1. Toque em **Listar dispositivos pareados** e conceda as permissões solicitadas.
2. Selecione a impressora e toque em **Conectar**.
3. Use as opções de impressão para enviar o recibo ou as réguas de teste.
4. Consulte, copie ou limpe o log apresentado no aplicativo. A rotina de teste de réguas ainda não envia dados de impressão.

## 🧱 Organização do Código

- `lib/main.dart`: tela de diagnóstico, interação do usuário e estado da conexão/impressão.
- `lib/services/bt_permission_helper.dart`: consulta e solicitação de permissões Bluetooth no Android.
- `lib/services/bt_printer_service.dart`: API Dart para comunicação pelo canal de plataforma.
- `lib/services/esc_pos_builder.dart`: construção encadeável de bytes ESC/POS, incluindo mapeamento de caracteres para CP850 e alternativas ASCII.
- `android/app/src/main/kotlin/.../MainActivity.kt`: implementação Android de descoberta de pareados, conexão RFCOMM, sonda, envio de bytes e desconexão.
- `android/app/src/main/AndroidManifest.xml`: permissões Bluetooth declaradas para as versões Android correspondentes.

## ℹ️ Escopo Atual

A integração Bluetooth nativa está implementada para Android e dispositivos já pareados. A sonda de status está disponível no serviço/canal nativo, mas ainda não está ligada a um controle na interface. A rotina de teste de réguas também está presente na tela, mas ainda não monta comandos para impressão. O código atual não implementa impressão por USB ou Wi-Fi, descoberta BLE, impressão de imagens/logotipos, geração de QR codes/códigos de barras, corte de papel ou abertura de gaveta.
