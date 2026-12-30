import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'services/bt_permission_helper.dart';
import 'services/bt_printer_service.dart';
import 'services/esc_pos_builder.dart';

void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PrinterDiagPage(),
    ),
  );
}

class PrinterDiagPage extends StatefulWidget {
  const PrinterDiagPage({super.key});

  @override
  State<PrinterDiagPage> createState() => _PrinterDiagPageState();
}

class _PrinterDiagPageState extends State<PrinterDiagPage>
    with WidgetsBindingObserver {
  final _printer = BtPrinterService();

  List<BtDevice> _devices = [];
  BtDevice? _selected;
  bool _connected = false;
  bool _busy = false;
  bool _permissionPermanentlyDenied = false;
  final int _columns = 32;
  String _log = 'Pronto para testar a SP120A BPI.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _printer.disconnect();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _permissionPermanentlyDenied) {
      _refreshPermissionFlag();
    }
  }

  void _setLog(String msg) {
    if (!mounted) return;
    setState(() => _log = msg);
  }

  Future<void> _refreshPermissionFlag() async {
    final blocked = await BtPermissionHelper.isAnyPermanentlyDenied();
    if (!mounted) return;
    setState(() => _permissionPermanentlyDenied = blocked);
  }

  Future<bool> _ensureBtPermissions() async {
    final outcome = await BtPermissionHelper.ensureBluetoothPermissions();
    if (!mounted) return false;

    switch (outcome) {
      case BtPermissionOutcome.granted:
        setState(() => _permissionPermanentlyDenied = false);
        return true;
      case BtPermissionOutcome.denied:
        setState(() => _permissionPermanentlyDenied = false);
        _setLog(
          'Permissões BLUETOOTH_CONNECT e BLUETOOTH_SCAN necessárias para pareados/conexão.',
        );
        return false;
      case BtPermissionOutcome.permanentlyDenied:
        setState(() => _permissionPermanentlyDenied = true);
        _setLog(
          'Permissão bloqueada permanentemente. Abra as configurações do app.',
        );
        return false;
    }
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadDevices() => _runBusy(() async {
        if (!await _ensureBtPermissions()) return;
        try {
          final list = await _printer.getPairedDevices();
          if (!mounted) return;
          setState(() {
            _devices = list;
            final stillExists = _selected != null &&
                list.any((d) => d.address == _selected!.address);
            _selected = stillExists
                ? list.firstWhere((d) => d.address == _selected!.address)
                : (list.isNotEmpty ? list.first : null);
          });
          _setLog('Encontrados ${list.length} dispositivo(s) pareado(s).');
        } catch (e) {
          _setLog('Erro ao listar: $e');
        }
      });

  Future<void> _connect() => _runBusy(() async {
        if (_selected == null) return;
        if (!await _ensureBtPermissions()) return;
        try {
          await _printer.connect(_selected!.address);
          if (!mounted) return;
          setState(() => _connected = true);
          _setLog('Conectado em ${_selected!.name} (${_selected!.address}).');
        } catch (e) {
          _setLog('Erro ao conectar: $e');
        }
      });

  Future<void> _disconnect() => _runBusy(() async {
        try {
          await _printer.disconnect();
        } finally {
          if (mounted) setState(() => _connected = false);
          _setLog('Desconectado.');
        }
      });

  Future<void> _testRulers() => _runBusy(() async {
        try {
          await _printer.writeBytes(EscPosBuilder(columns: 32).build());
          _setLog('Réguas de 32 e 48 colunas enviadas.');
        } catch (e) {
          _setLog('Erro ao enviar réguas: $e');
        }
      });

Future<void> _printReceipt32Cols() => _runBusy(() async {
      try {
        final bytes = EscPosBuilder(columns: 32)
            .init()
            .codePage(2) // CP850 (ajuste para 3 se sua SP120A BPI preferir CP860)
            .alignCenter()
            .bold(true)
            .line('RECIBO SP120A BPI')
            .bold(false)
            .alignLeft()
            .divider()
            .leftRight('Café expresso', 'R\$ 6,00')
            .leftRight('Pão de queijo', 'R\$ 5,00')
            .divider()
            .bold(true)
            .leftRight('TOTAL', 'R\$ 11,00')
            .bold(false)
            .feed(3)
            .build();

        await _printer.writeBytes(bytes);
        _setLog('Recibo impresso em 32 colunas.');
      } catch (e) {
        _setLog('Falha ao imprimir (verifique papel/tampa/conexão): $e');
      }
    });

  Future<void> _testReceipt() => _runBusy(() async {
        try {
          final bytes = EscPosBuilder(columns: _columns)
              .init()
              .alignCenter()
              .bold(true)
              .line('TESTE SP120A BPI')
              .bold(false)
              .alignLeft()
              .divider()
              .leftRight('Cafe expresso', 'R\$ 6,00')
              .leftRight('Pao de queijo', 'R\$ 5,00')
              .divider()
              .bold(true)
              .leftRight('TOTAL', 'R\$ 11,00')
              .bold(false)
              .feed(3)
              .build();
          await _printer.writeBytes(bytes);
          _setLog('Recibo de teste enviado ($_columns colunas).');
        } catch (e) {
          _setLog('Erro ao imprimir recibo: $e');
        }
      });

  Future<void> _copyLog() async {
    await Clipboard.setData(ClipboardData(text: _log));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Log copiado para a área de transferência.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnóstico SP120A BPI')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_permissionPermanentlyDenied) ...[
                Card(
                  color: Colors.amber.shade100,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Permissões Bluetooth bloqueadas nas configurações.',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: openAppSettings,
                          child: const Text('Abrir configurações do app'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                onPressed: _busy ? null : _loadDevices,
                child: const Text('1. Listar dispositivos pareados'),
              ),
              const SizedBox(height: 8),
              DropdownButton<BtDevice>(
                isExpanded: true,
                value: _selected,
                hint: const Text('Selecione a impressora'),
                items: _devices
                    .map(
                      (d) => DropdownMenuItem(
                        value: d,
                        child: Text(
                          '${d.name} (${d.address})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _busy ? null : (v) => setState(() => _selected = v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: (!_busy && _selected != null && !_connected)
                          ? _connect
                          : null,
                      child: const Text('Conectar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (!_busy && _connected) ? _disconnect : null,
                      child: const Text('Desconectar'),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
             
              ElevatedButton(
                onPressed: (!_busy && _connected) ? _printReceipt32Cols : null,
                child: const Text('2. Imprimir Recibo (32 cols)'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: (!_busy && _connected) ? _testRulers : null,
                child: const Text('3. Imprimir Réguas (32 vs 48 cols)'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: (!_busy && _connected) ? _testReceipt : null,
                child: const Text('4. Imprimir Recibo de Teste'),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Log',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: _copyLog,
                        child: const Text('Copiar'),
                      ),
                      TextButton(
                        onPressed: () => _setLog(''),
                        child: const Text('Limpar'),
                      ),
                    ],
                  ),
                ],
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 80, maxHeight: 220),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(_log),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}