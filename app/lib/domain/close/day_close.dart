/// Expenses and the daily close (F11).
library;

import 'dart:convert';

import '../money/money.dart';

enum ExpenseKind {
  rent,
  salary,
  generator,
  electricity,
  other;

  static ExpenseKind fromCode(String code) =>
      values.asNameMap()[code] ?? ExpenseKind.other;
}

class ExpenseDraft {
  const ExpenseDraft({
    required this.kind,
    required this.amount,
    required this.day,
    this.note,
    this.fromCash = true,
  });

  final ExpenseKind kind;
  final Iqd amount;

  /// Calendar date (UTC midnight).
  final DateTime day;
  final String? note;

  /// Paid from the drawer today, so it lowers the expected cash.
  final bool fromCash;
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.kind,
    required this.amount,
    required this.day,
    required this.fromCash,
    this.note,
  });

  final String id;
  final ExpenseKind kind;
  final Iqd amount;
  final DateTime day;
  final bool fromCash;
  final String? note;
}

/// The start and end of a local calendar day, as UTC milliseconds
/// (end exclusive). Stored timestamps are UTC; a pharmacy's day is local.
({int start, int end}) dayRange(DateTime day) {
  final start = DateTime(day.year, day.month, day.day);
  final end = DateTime(day.year, day.month, day.day + 1);
  return (
    start: start.toUtc().millisecondsSinceEpoch,
    end: end.toUtc().millisecondsSinceEpoch,
  );
}

/// One day's totals, computed from that day's sales, movements, payments and
/// expenses.
class DaySummary {
  const DaySummary({
    required this.day,
    this.saleCount = 0,
    this.cashSales = Iqd.zero,
    this.accountSales = Iqd.zero,
    this.cardSales = Iqd.zero,
    this.discounts = Iqd.zero,
    this.cashRefunds = Iqd.zero,
    this.accountRefunds = Iqd.zero,
    this.customerPaymentsCash = Iqd.zero,
    this.customerPaymentsOther = Iqd.zero,
    this.supplierPaymentsCash = Iqd.zero,
    this.supplierPaymentsOther = Iqd.zero,
    this.expensesCash = Iqd.zero,
    this.expensesOther = Iqd.zero,
    this.costOfSales = Iqd.zero,
    this.costOfReturns = Iqd.zero,
  });

  /// Calendar date (UTC midnight).
  final DateTime day;
  final int saleCount;

  /// After discounts.
  final Iqd cashSales;
  final Iqd accountSales;
  final Iqd cardSales;
  final Iqd discounts;
  final Iqd cashRefunds;
  final Iqd accountRefunds;
  final Iqd customerPaymentsCash;
  final Iqd customerPaymentsOther;
  final Iqd supplierPaymentsCash;
  final Iqd supplierPaymentsOther;
  final Iqd expensesCash;
  final Iqd expensesOther;

  /// What the units sold cost the pharmacy (real cost after bonus units).
  final Iqd costOfSales;

  /// Cost of the units returned today, which go back on the shelf.
  final Iqd costOfReturns;

  Iqd get totalSales => cashSales + accountSales + cardSales;
  Iqd get refunds => cashRefunds + accountRefunds;
  Iqd get netSales => totalSales - refunds;
  Iqd get expenses => expensesCash + expensesOther;
  Iqd get grossProfit => netSales - (costOfSales - costOfReturns);
  Iqd get netProfit => grossProfit - expenses;

  /// Cash that should be in the drawer from today's activity.
  Iqd get expectedCash =>
      cashSales -
      cashRefunds +
      customerPaymentsCash -
      supplierPaymentsCash -
      expensesCash;

  bool get isEmpty =>
      saleCount == 0 &&
      refunds.isZero &&
      (customerPaymentsCash + customerPaymentsOther).isZero &&
      (supplierPaymentsCash + supplierPaymentsOther).isZero &&
      expenses.isZero;

  Map<String, Object> toJson() => {
    'sale_count': saleCount,
    'cash_sales': cashSales.value,
    'account_sales': accountSales.value,
    'card_sales': cardSales.value,
    'discounts': discounts.value,
    'cash_refunds': cashRefunds.value,
    'account_refunds': accountRefunds.value,
    'customer_payments_cash': customerPaymentsCash.value,
    'customer_payments_other': customerPaymentsOther.value,
    'supplier_payments_cash': supplierPaymentsCash.value,
    'supplier_payments_other': supplierPaymentsOther.value,
    'expenses_cash': expensesCash.value,
    'expenses_other': expensesOther.value,
    'cost_of_sales': costOfSales.value,
    'cost_of_returns': costOfReturns.value,
  };

  String encode() => jsonEncode(toJson());

  factory DaySummary.decode(DateTime day, String json) {
    final m = jsonDecode(json) as Map<String, Object?>;
    Iqd v(String k) => Iqd((m[k] as int?) ?? 0);
    return DaySummary(
      day: day,
      saleCount: (m['sale_count'] as int?) ?? 0,
      cashSales: v('cash_sales'),
      accountSales: v('account_sales'),
      cardSales: v('card_sales'),
      discounts: v('discounts'),
      cashRefunds: v('cash_refunds'),
      accountRefunds: v('account_refunds'),
      customerPaymentsCash: v('customer_payments_cash'),
      customerPaymentsOther: v('customer_payments_other'),
      supplierPaymentsCash: v('supplier_payments_cash'),
      supplierPaymentsOther: v('supplier_payments_other'),
      expensesCash: v('expenses_cash'),
      expensesOther: v('expenses_other'),
      costOfSales: v('cost_of_sales'),
      costOfReturns: v('cost_of_returns'),
    );
  }
}

/// A closed day.
class DayCloseRecord {
  const DayCloseRecord({
    required this.id,
    required this.day,
    required this.summary,
    required this.counted,
    required this.closedAt,
    required this.userId,
    this.note,
  });

  final String id;
  final DateTime day;

  /// The totals as they were at close time.
  final DaySummary summary;
  final Iqd counted;

  /// UTC.
  final DateTime closedAt;
  final String userId;
  final String? note;

  Iqd get expected => summary.expectedCash;

  /// Positive: more cash than expected.
  Iqd get difference => counted - expected;
}
