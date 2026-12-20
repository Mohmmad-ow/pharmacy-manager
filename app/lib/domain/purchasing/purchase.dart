/// Receiving a supplier invoice (F06).
library;

import '../money/money.dart';
import '../stock/quantity.dart';

enum Currency {
  iqd('IQD'),
  usd('USD');

  const Currency(this.code);
  final String code;
}

/// One invoice line. [unitCost] is in the invoice currency: dinars, or US
/// cents for a dollar invoice.
class PurchaseLineDraft {
  const PurchaseLineDraft({
    required this.medicineId,
    required this.unitId,
    required this.unit,
    required this.qty,
    required this.unitCost,
    required this.batchNo,
    required this.expiry,
    this.bonusQty = 0,
  });

  final String medicineId;
  final String unitId;
  final SaleUnit unit;
  final int qty;
  final int bonusQty;
  final int unitCost;
  final String batchNo;
  final DateTime expiry;

  Quantity get paidBase => unit.of(qty);
  Quantity get bonusBase => unit.of(bonusQty);
  Quantity get totalBase => paidBase + bonusBase;
}

/// A whole invoice as entered on the receive screen.
class PurchaseDraft {
  const PurchaseDraft({
    required this.supplierId,
    required this.invoiceNo,
    required this.invoiceDate,
    required this.currency,
    required this.lines,
    this.rate,
  });

  final String supplierId;
  final String invoiceNo;
  final DateTime invoiceDate;
  final Currency currency;

  /// Required for a dollar invoice.
  final ExchangeRate? rate;
  final List<PurchaseLineDraft> lines;

  /// Line cost in dinars (dollar lines converted at [rate]).
  Iqd lineTotalIqd(PurchaseLineDraft l) {
    final total = l.unitCost * l.qty;
    return currency == Currency.iqd ? Iqd(total) : rate!.toIqd(UsdCents(total));
  }

  /// Unit cost in dinars.
  Iqd unitCostIqd(PurchaseLineDraft l) => currency == Currency.iqd
      ? Iqd(l.unitCost)
      : rate!.toIqd(UsdCents(l.unitCost));

  /// Real cost per base unit after bonus units.
  Iqd realCostPerBase(PurchaseLineDraft l) {
    final base = l.totalBase.base;
    final total = lineTotalIqd(l).value;
    return Iqd((total + base ~/ 2) ~/ base);
  }

  Iqd get totalIqd => Iqd.sum(lines.map(lineTotalIqd));

  /// Problems that stop the invoice from saving.
  List<PurchaseProblem> validate({DateTime? today}) {
    final p = <PurchaseProblem>[];
    if (invoiceNo.trim().isEmpty) p.add(PurchaseProblem.invoiceNoRequired);
    if (currency == Currency.usd && rate == null) {
      p.add(PurchaseProblem.rateRequired);
    }
    if (lines.isEmpty) p.add(PurchaseProblem.noLines);
    for (final l in lines) {
      if (l.qty <= 0) p.add(PurchaseProblem.qtyPositive);
      if (l.bonusQty < 0) p.add(PurchaseProblem.bonusNegative);
      if (l.unitCost < 0) p.add(PurchaseProblem.costNegative);
      if (l.batchNo.trim().isEmpty) p.add(PurchaseProblem.batchRequired);
      if (today != null && !l.expiry.isAfter(today)) {
        p.add(PurchaseProblem.expired);
      }
    }
    return p.toSet().toList();
  }
}

enum PurchaseProblem {
  invoiceNoRequired,
  rateRequired,
  noLines,
  qtyPositive,
  bonusNegative,
  costNegative,
  batchRequired,
  expired,
}
