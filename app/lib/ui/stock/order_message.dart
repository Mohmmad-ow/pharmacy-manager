import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/stock/orders.dart';
import '../../domain/stock/reports.dart';
import '../common/common.dart';
import '../services_scope.dart';

/// Shows the order as text, to copy or send (F08).
Future<void> showOrderMessage(
  BuildContext context, {
  required String? supplierName,
  required List<OrderLine> lines,
}) async {
  final l = context.l10n;
  final arabic = context.isArabic;
  final pharmacy = await context.services.pharmacyName();
  if (!context.mounted) return;
  final text = reorderMessage(
    pharmacyName: pharmacy == null || pharmacy.isEmpty
        ? l.pharmacyNameDefault
        : pharmacy,
    supplierName: supplierName,
    arabic: arabic,
    lines: [
      for (final x in lines)
        if (x.qty > 0)
          (
            name: x.nameEn.isNotEmpty ? x.nameEn : x.nameAr,
            strength: x.strength,
            qty: x.qty,
            unit: unitLabel(l, x.unit),
          ),
    ],
  );
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.orderMessage),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(child: SelectableText(text)),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (c.mounted) Navigator.pop(c);
            if (context.mounted) context.toast(l.copied);
          },
          child: Text(l.copy),
        ),
        FilledButton.icon(
          onPressed: () async {
            Navigator.pop(c);
            // The share sheet offers WhatsApp on phones and tablets.
            await SharePlus.instance.share(ShareParams(text: text));
          },
          icon: const Icon(Icons.share_outlined),
          label: Text(l.sendOrder),
        ),
      ],
    ),
  );
}
