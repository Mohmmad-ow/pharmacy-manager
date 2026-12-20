/// What a printed receipt shows (F15). Built from a saved sale, so a receipt
/// can be printed again at any time.
library;

import '../money/money.dart';
import 'sale.dart';

class ReceiptLine {
  const ReceiptLine({
    required this.nameAr,
    required this.nameEn,
    required this.strength,
    required this.unit,
    required this.qty,
    required this.unitPrice,
  });

  final String nameAr;
  final String nameEn;
  final String strength;

  /// `box`, `strip` or `unit`.
  final String unit;
  final int qty;
  final Iqd unitPrice;

  Iqd get total => unitPrice * qty;
}

class ReceiptData {
  const ReceiptData({
    required this.saleId,
    required this.receiptNo,
    required this.at,
    required this.clerk,
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.payment,
    this.status = 'completed',
    this.customerName,
    this.customerBalance,
  });

  final String saleId;
  final String receiptNo;

  /// When the sale was saved (UTC).
  final DateTime at;
  final String clerk;
  final List<ReceiptLine> lines;
  final Iqd subtotal;
  final Iqd discount;
  final Iqd total;
  final PaymentMethod payment;

  /// `completed`, `returned` or `voided`.
  final String status;
  final String? customerName;

  /// What the customer owes after this sale, for sales on account.
  final Iqd? customerBalance;
}

/// Iraq keeps UTC+3 all year (no daylight saving), so receipts show Baghdad
/// time without a time-zone database.
DateTime baghdadTime(DateTime utc) => utc.toUtc().add(const Duration(hours: 3));
