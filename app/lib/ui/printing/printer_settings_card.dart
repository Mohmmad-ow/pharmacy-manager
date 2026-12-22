import 'package:material_ui/material_ui.dart';

import '../../data/printing/receipt_printer.dart';
import '../../domain/printing/escpos.dart';
import '../common/common.dart';
import '../l10n/app_localizations.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'print_preview.dart';

/// Receipt printer set-up in Settings: address, paper width and a test page.
class PrinterSettingsCard extends StatefulWidget {
  const PrinterSettingsCard({super.key});

  @override
  State<PrinterSettingsCard> createState() => _PrinterSettingsCardState();
}

class _PrinterSettingsCardState extends State<PrinterSettingsCard> {
  final _host = TextEditingController();
  final _port = TextEditingController(text: '9100');
  PaperWidth _paper = PaperWidth.mm80;
  PrinterConnection _connection = PrinterConnection.network;
  String? _printer;

  /// Printers installed in Windows; null until they have been listed.
  List<String>? _installed;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final printer = context.services.printer;
    printer.load().then((s) {
      if (!mounted) return;
      setState(() {
        // On Windows most receipt printers are USB, so that comes first.
        _connection = printer.system == null
            ? PrinterConnection.network
            : s.configured
            ? s.connection
            : PrinterConnection.windows;
        _printer = s.windowsPrinter;
        _host.text = s.host ?? '';
        _port.text = '${s.port}';
        _paper = s.paper;
      });
      _list();
    });
  }

  Future<void> _list() async {
    final system = context.services.printer.system;
    if (system == null) return;
    List<String> found;
    try {
      found = await system.list();
    } on Object {
      found = const [];
    }
    if (mounted) setState(() => _installed = found);
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  PrinterSettings get _settings => PrinterSettings(
    connection: _connection,
    windowsPrinter: _printer,
    host: _host.text.trim().isEmpty ? null : _host.text.trim(),
    port: int.tryParse(_port.text.trim()) ?? 9100,
    paper: _paper,
  );

  Future<void> _save() async {
    await context.services.printer.save(_settings);
    if (mounted) context.toast(context.l10n.saved);
  }

  Future<void> _test() async {
    await _save();
    if (!mounted) return;
    final l = context.l10n;
    final name = await context.services.pharmacyName();
    if (!mounted) return;
    final logo = await loadReceiptLogo(context);
    if (!mounted) return;
    await showPrintPreview(
      context,
      title: l.testPageTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReceiptHeader(name: name ?? l.pharmacyNameDefault, logo: logo),
          const SizedBox(height: 8),
          Text(l.testPageTitle, textAlign: TextAlign.center),
          Text(
            '${_paper == PaperWidth.mm58 ? l.paper58 : l.paper80} · '
            '${_paper.dots} dots',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'أبجد هوز حطي كلمن — ABC 123 ٠١٢٣',
            textAlign: TextAlign.center,
          ),
          const Divider(color: Colors.black),
        ],
      ),
    );
  }

  Widget _installedPicker(AppLocalizations l, PmTokens t) {
    final installed = _installed;
    final names = {...?installed, ?_printer}.toList();
    final gone =
        installed != null && _printer != null && !installed.contains(_printer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                // Rebuilt when the list arrives, so it shows the saved choice.
                key: ValueKey('installed-${names.join('|')}'),
                initialValue: _printer,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.printerChoose),
                items: [
                  for (final n in names)
                    DropdownMenuItem(
                      value: n,
                      child: Text(n, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _printer = v),
              ),
            ),
            IconButton(
              key: const Key('printer-refresh'),
              tooltip: l.printerRefresh,
              onPressed: _list,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (gone || (installed != null && installed.isEmpty)) ...[
          const SizedBox(height: 8),
          Text(
            gone ? l.printerGone : l.printerNoneInstalled,
            style: TextStyle(color: t.danger),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.printerSettings,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              context.services.printer.system == null
                  ? l.printerHelp
                  : l.printerHelpWindows,
              style: TextStyle(color: t.text2),
            ),
            const SizedBox(height: 12),
            if (context.services.printer.system != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('printer-windows'),
                    label: Text(l.printerInstalled),
                    selected: _connection == PrinterConnection.windows,
                    onSelected: (_) =>
                        setState(() => _connection = PrinterConnection.windows),
                  ),
                  ChoiceChip(
                    key: const Key('printer-network'),
                    label: Text(l.printerNetwork),
                    selected: _connection == PrinterConnection.network,
                    onSelected: (_) =>
                        setState(() => _connection = PrinterConnection.network),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_connection == PrinterConnection.windows)
              _installedPicker(l, t)
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('printer-host'),
                      controller: _host,
                      textDirection: TextDirection.ltr,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: l.printerHost,
                        hintText: '192.168.1.50',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: _port,
                      textDirection: TextDirection.ltr,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.printerPort),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.paperWidth),
                SegmentedButton<PaperWidth>(
                  segments: [
                    ButtonSegment(
                      value: PaperWidth.mm58,
                      label: Text(l.paper58),
                    ),
                    ButtonSegment(
                      value: PaperWidth.mm80,
                      label: Text(l.paper80),
                    ),
                  ],
                  selected: {_paper},
                  onSelectionChanged: (s) => setState(() => _paper = s.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  key: const Key('printer-save'),
                  onPressed: _save,
                  child: Text(l.save),
                ),
                OutlinedButton.icon(
                  key: const Key('printer-test'),
                  onPressed: _test,
                  icon: const Icon(Icons.print_outlined),
                  label: Text(l.testPrint),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
