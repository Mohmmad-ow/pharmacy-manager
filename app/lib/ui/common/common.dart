import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/purchasing/purchase.dart';
import '../../domain/stock/quantity.dart';
import '../../domain/stock/reports.dart';
import '../format/format.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

extension UiContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  Formats get fmt {
    final prefs = PmTheme.of(this).prefs;
    return Formats(
      languageCode: prefs.locale.languageCode,
      westernDigits: prefs.westernDigits,
    );
  }

  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';

  void toast(String message) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        // A strip across a PC screen is hard to read.
        width: MediaQuery.sizeOf(this).width >= 600 ? 440 : null,
      ),
    );
}

/// Display name for a stored unit code (box, strip, unit).
String unitLabel(AppLocalizations l, String code) => switch (code) {
  'box' => l.unitBox,
  'strip' => l.unitStrip,
  _ => l.unitUnit,
};

/// "2 boxes + 12 tablets" when the medicine has a bigger unit, else "60 tablets".
String stockText(
  BuildContext c,
  Quantity stock,
  String baseUnit,
  SaleUnit? big,
) {
  final l = c.l10n;
  final f = c.fmt;
  if (big == null || stock.base < big.basePerUnit) {
    return l.stockPlain(f.number(stock.base), baseUnit);
  }
  final s = big.split(stock);
  if (s.remainder == 0) {
    return l.stockPlain(f.number(s.whole), unitLabel(l, big.name));
  }
  return l.stockBoxesPlus(
    f.number(s.whole),
    unitLabel(l, big.name),
    f.number(s.remainder),
    baseUnit,
  );
}

/// Medicine name in the UI language, falling back to the other name.
String medicineName(BuildContext c, String ar, String en) {
  if (c.isArabic) return ar.trim().isNotEmpty ? ar : en;
  return en.trim().isNotEmpty ? en : ar;
}

/// "12 days left" / "expired 3 days ago", in the user's digits.
String expiryText(BuildContext c, DateTime expiry, DateTime today) {
  final d = daysUntil(expiry, today);
  return c.fmt.digits(d >= 0 ? c.l10n.daysLeft(d) : c.l10n.daysAgo(-d));
}

/// Colour for an expiry date: red when expired or within 30 days, amber
/// within 90.
Color? expiryColor(BuildContext c, DateTime expiry, DateTime today) {
  final t = PmTheme.of(c).tokens;
  final d = daysUntil(expiry, today);
  if (d <= 30) return t.danger;
  if (d <= 90) return t.warning;
  return null;
}

String catalogueProblemText(AppLocalizations l, CatalogueProblem p) =>
    switch (p) {
      CatalogueProblem.nameRequired => l.problemNameRequired,
      CatalogueProblem.scientificRequired => l.problemScientificRequired,
      CatalogueProblem.baseUnitRequired => l.problemBaseUnitRequired,
      CatalogueProblem.priceNegative => l.problemPriceNegative,
      CatalogueProblem.minStockNegative => l.problemMinStockNegative,
      CatalogueProblem.unitRequired => l.problemUnitRequired,
      CatalogueProblem.unitSize => l.problemUnitSize,
      CatalogueProblem.unitDuplicate => l.problemUnitDuplicate,
      CatalogueProblem.unitDefault => l.problemUnitDefault,
      CatalogueProblem.expiryRequired => l.problemExpiryRequired,
    };

String purchaseProblemText(AppLocalizations l, PurchaseProblem p) =>
    switch (p) {
      PurchaseProblem.invoiceNoRequired => l.problemInvoiceNo,
      PurchaseProblem.rateRequired => l.problemRate,
      PurchaseProblem.noLines => l.problemNoLines,
      PurchaseProblem.qtyPositive => l.problemQty,
      PurchaseProblem.bonusNegative => l.problemBonus,
      PurchaseProblem.costNegative => l.problemCost,
      PurchaseProblem.batchRequired => l.problemBatch,
      PurchaseProblem.expired => l.problemExpired,
    };

/// Centered icon, title and hint for empty lists.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.hint,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = PmTheme.of(context).tokens;
    return Center(
      // Scrolls where there is little height, such as a phone with its
      // keyboard open.
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: t.text3),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (hint != null) ...[
                const SizedBox(height: 6),
                Text(
                  hint!,
                  style: TextStyle(color: t.text2),
                  textAlign: TextAlign.center,
                ),
              ],
              if (action != null) ...[const SizedBox(height: 16), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small coloured label, e.g. "Low" or "Out of stock".
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

/// A label above a value, used in summary cards.
class Kpi extends StatelessWidget {
  const Kpi({super.key, required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = PmTheme.of(context).tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(color: t.text2, fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}

/// Yes/no dialog. Returns true when confirmed.
Future<bool> confirm(
  BuildContext context, {
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final l = context.l10n;
  final t = PmTheme.of(context).tokens;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: t.danger)
              : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Keeps a widget's width readable on wide screens.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = 960});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topStart,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
