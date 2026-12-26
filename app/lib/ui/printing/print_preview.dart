import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/printing/receipt_printer.dart';
import '../../domain/printing/escpos.dart';
import '../../domain/sales/receipt.dart';
import '../../domain/sales/sale.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../l10n/app_localizations.dart';
import '../labels/label_screen.dart';
import '../services_scope.dart';
import '../theme/tokens.dart';

/// Logical width receipts are laid out at. Printing scales the picture to the
/// paper's dots, so 58 mm and 80 mm share one layout.
const receiptLogicalWidth = 300.0;

/// Shows [child] as it will print, with Print and Close buttons.
Future<void> showPrintPreview(
  BuildContext context, {
  required String title,
  required Widget child,
  List<Widget> extraActions = const [],
}) {
  // Setup shows this before the app's own scope exists above the navigator.
  final services = ServicesScope.of(context);
  return showDialog<void>(
    context: context,
    builder: (c) => ServicesScope(
      services: services,
      child: _PrintPreview(
        title: title,
        extraActions: extraActions,
        child: child,
      ),
    ),
  );
}

/// The logo (when there is one) and the pharmacy's name, on every print-out.
class ReceiptHeader extends StatelessWidget {
  const ReceiptHeader({super.key, required this.name, this.logo});

  final String name;
  final Uint8List? logo;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (logo != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Image.memory(
            logo!,
            key: const Key('receipt-logo'),
            height: 72,
            gaplessPlayback: true,
          ),
        ),
      Text(
        name,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

/// Loads the logo and decodes it, so it is there when the page is printed.
Future<Uint8List?> loadReceiptLogo(BuildContext context) async {
  final logo = await ServicesScope.of(context).pharmacyLogo();
  if (logo == null || !context.mounted) return null;
  var ok = true;
  await precacheImage(
    MemoryImage(logo),
    context,
    onError: (_, _) => ok = false,
  );
  return ok ? logo : null;
}

class _PrintPreview extends StatefulWidget {
  const _PrintPreview({
    required this.title,
    required this.child,
    required this.extraActions,
  });

  final String title;
  final Widget child;
  final List<Widget> extraActions;

  @override
  State<_PrintPreview> createState() => _PrintPreviewState();
}

class _PrintPreviewState extends State<_PrintPreview> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _print() async {
    final l = context.l10n;
    final printer = ServicesScope.of(context).printer;
    setState(() => _busy = true);
    try {
      final settings = await printer.load();
      if (!settings.configured) throw const PrinterNotConfigured();
      final bytes = await renderForPrinter(_key, settings.paper);
      await printer.send(bytes, settings: settings);
      if (mounted) context.toast(l.printed);
    } on PrinterNotConfigured {
      if (mounted) context.toast(l.printerNotSet);
    } on PrinterException catch (e) {
      if (mounted) context.toast(printerProblemText(l, e.problem));
    } catch (e) {
      if (mounted) context.toast(l.printFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: RepaintBoundary(
            key: _key,
            child: ReceiptPaper(
              child: ServicesScope.of(context).demo
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l.demoPrintMark,
                          key: const Key('demo-print-mark'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Divider(color: Colors.black),
                        widget.child,
                      ],
                    )
                  : widget.child,
            ),
          ),
        ),
      ),
      actions: [
        ...widget.extraActions,
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
        FilledButton.icon(
          key: const Key('print'),
          onPressed: _busy ? null : _print,
          icon: _busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.print_outlined),
          label: Text(l.print),
        ),
      ],
    );
  }
}

String printerProblemText(AppLocalizations l, PrinterProblem p) => switch (p) {
  PrinterProblem.offline => l.printerOffline,
  PrinterProblem.paper => l.printerPaper,
  PrinterProblem.notFound => l.printerGone,
  PrinterProblem.refused => l.printerRefused,
};

/// Renders the widget under [key] at the paper's width and encodes it for an
/// ESC/POS printer.
Future<Uint8List> renderForPrinter(GlobalKey key, PaperWidth paper) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(
    pixelRatio: paper.dots / boundary.size.width,
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return escPosRaster(data!.buffer.asUint8List(), image.width, image.height);
  } finally {
    image.dispose();
  }
}

/// White paper with black text, whatever the app's theme and text size.
class ReceiptPaper extends StatelessWidget {
  const ReceiptPaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
    child: Container(
      width: receiptLogicalWidth,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Colors.black,
          fontSize: 13,
          height: 1.35,
          fontFamily: PmTokens.font,
          fontFamilyFallback: PmTokens.fallbackFonts,
        ),
        child: IconTheme(
          data: const IconThemeData(color: Colors.black),
          child: child,
        ),
      ),
    ),
  );
}

/// The printed receipt (F15).
class ReceiptView extends StatelessWidget {
  const ReceiptView({
    super.key,
    required this.receipt,
    required this.pharmacyName,
    this.logo,
  });

  final ReceiptData receipt;
  final String pharmacyName;
  final Uint8List? logo;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final r = receipt;
    const bold = TextStyle(fontWeight: FontWeight.w700);
    Widget row(String a, String b, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Expanded(child: Text(a, style: style)),
          Text(b, style: style),
        ],
      ),
    );
    const rule = Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Divider(height: 1, thickness: 1, color: Colors.black),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ReceiptHeader(name: pharmacyName, logo: logo),
        const SizedBox(height: 6),
        row(l.receiptNo, f.code(r.receiptNo)),
        row('', receiptTime(f, r.at)),
        row(l.clerk, clerkName(l, r.clerk)),
        if (r.status != 'completed')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              statusText(l, r.status),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        rule,
        for (final x in r.lines) ...[
          Text(
            '${medicineName(context, x.nameAr, x.nameEn)} \u2066${x.strength}\u2069'
                .trim(),
            style: bold,
          ),
          row(
            '${f.number(x.qty)} ${unitLabel(l, x.unit)} × ${f.money(x.unitPrice)}',
            f.money(x.total),
          ),
          const SizedBox(height: 4),
        ],
        rule,
        if (!r.discount.isZero) ...[
          row(l.subtotal, f.money(r.subtotal)),
          row(l.discount, '-${f.money(r.discount)}'),
        ],
        row(
          l.total,
          f.money(r.total),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        row(l.payment, paymentText(l, r.payment)),
        if (r.customerName != null) row(l.customer, r.customerName!),
        if (r.customerBalance != null)
          row(l.balanceOwed, f.money(r.customerBalance!), style: bold),
        rule,
        Text(l.receiptThanks, textAlign: TextAlign.center),
      ],
    );
  }
}

/// "20 Dec 2026 · 14:05" in Baghdad time.
String receiptTime(Formats f, DateTime utc) {
  final t = baghdadTime(utc);
  String two(int n) => n.toString().padLeft(2, '0');
  // fmt.date converts to local time; pass a UTC date built from Baghdad's
  // calendar day so the date matches the time beside it.
  final day = DateTime(t.year, t.month, t.day, 12);
  return '${f.date(day)} · ${f.digits('${two(t.hour)}:${two(t.minute)}')}';
}

String clerkName(AppLocalizations l, String userId) =>
    userId == 'owner' ? l.owner : userId;

String paymentText(AppLocalizations l, PaymentMethod p) => switch (p) {
  PaymentMethod.cash => l.payCash,
  PaymentMethod.account => l.payAccount,
  PaymentMethod.card => l.payCard,
};

String statusText(AppLocalizations l, String status) => switch (status) {
  'returned' => l.statusReturned,
  'voided' => l.statusVoided,
  _ => l.statusCompleted,
};

/// Loads a saved sale and shows its receipt, ready to print.
Future<void> showReceipt(BuildContext context, String saleId) async {
  final s = ServicesScope.of(context);
  final receipt = await s.sales.receipt(saleId);
  final name = await s.pharmacyName();
  if (!context.mounted) return;
  final logo = await loadReceiptLogo(context);
  if (!context.mounted) return;
  await showPrintPreview(
    context,
    title: '${context.l10n.receipt} ${context.fmt.code(receipt.receiptNo)}',
    extraActions: [
      TextButton.icon(
        key: const Key('sale-labels'),
        onPressed: () => openSaleLabels(context, saleId),
        icon: const Icon(Icons.label_outline),
        label: Text(context.l10n.instructionLabel),
      ),
    ],
    child: ReceiptView(
      receipt: receipt,
      pharmacyName: name ?? context.l10n.pharmacyNameDefault,
      logo: logo,
    ),
  );
}
