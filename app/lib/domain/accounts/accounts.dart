/// Supplier and customer accounts (F09, F10).
library;

import '../money/money.dart';
import '../stock/movement.dart';

/// How a payment was made. Only cash changes the drawer at the daily close.
enum PayMethod {
  cash,
  transfer;

  static PayMethod fromCode(String code) => values.byName(code);
}

/// A supplier or customer with their balance.
///
/// For a supplier the balance is what the pharmacy owes them; for a customer
/// it is what they owe the pharmacy. Negative means credit the other way.
class PartySummary {
  const PartySummary({
    required this.type,
    required this.id,
    required this.name,
    required this.balance,
    this.phone,
    this.note,
    this.kind,
    this.creditLimit,
    this.lastPaymentAt,
    this.lastPayment,
  });

  final PartyType type;
  final String id;
  final String name;
  final String? phone;
  final String? note;

  /// Suppliers only: `wholesaler`, `company` or `other`.
  final String? kind;

  /// Customers only.
  final Iqd? creditLimit;
  final Iqd balance;

  /// UTC.
  final DateTime? lastPaymentAt;
  final Iqd? lastPayment;

  bool get overLimit =>
      creditLimit != null && creditLimit!.value > 0 && balance > creditLimit!;
}

/// What a new or edited supplier or customer looks like on the form.
class PartyDraft {
  const PartyDraft({
    required this.type,
    required this.name,
    this.id,
    this.phone,
    this.note,
    this.kind,
    this.creditLimit,
  });

  final PartyType type;
  final String? id;
  final String name;
  final String? phone;
  final String? note;
  final String? kind;
  final Iqd? creditLimit;
}

/// What a statement line came from.
enum StatementKind { purchase, saleOnAccount, returned, payment, adjust }

/// One line of a supplier or customer statement, oldest first.
class StatementEntry {
  const StatementEntry({
    required this.at,
    required this.kind,
    required this.amount,
    required this.balanceAfter,
    this.reference,
    this.note,
    this.method,
  });

  /// UTC.
  final DateTime at;
  final StatementKind kind;

  /// Signed like the balance: positive adds to what is owed.
  final Iqd amount;
  final Iqd balanceAfter;

  /// Invoice or receipt number, when there is one.
  final String? reference;
  final String? note;

  /// Payments only.
  final PayMethod? method;
}

/// Turns an Iraqi phone number as people write it (0770 123 4567,
/// +964 770…, ٠٧٧٠…) into the international digits WhatsApp links need
/// (9647701234567). Returns null when it does not look like a phone number.
String? internationalPhone(String raw) {
  final b = StringBuffer();
  for (final r in raw.runes) {
    if (r >= 0x30 && r <= 0x39) {
      b.writeCharCode(r);
    } else if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(r - 0x0660 + 0x30); // Arabic-Indic
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(r - 0x06F0 + 0x30); // Eastern Arabic-Indic
    }
  }
  var d = b.toString();
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('964')) {
    d = d.substring(3);
    if (d.startsWith('0')) d = d.substring(1);
  } else if (d.startsWith('0')) {
    d = d.substring(1);
  } else if (raw.trim().startsWith('+')) {
    // Another country: keep it as written.
    return d.length >= 8 ? d : null;
  }
  if (d.length != 10 || !d.startsWith('7')) return null;
  return '964$d';
}

/// The Arabic reminder for a customer who owes money. The amount uses
/// Western digits with separators so it reads the same on every phone.
String reminderMessage({
  required String customerName,
  required Iqd balance,
  String? pharmacyName,
}) {
  final amount = groupThousands(balance.value);
  final from = pharmacyName == null || pharmacyName.trim().isEmpty
      ? 'الصيدلية'
      : 'صيدلية ${pharmacyName.trim()}';
  return 'مرحباً $customerName،\n'
      'نود تذكيركم بأن المبلغ المتبقي في حسابكم لدى $from هو $amount دينار.\n'
      'شكراً لتعاملكم معنا.';
}

/// `https://wa.me/<phone>?text=…`, or null when the phone is not usable.
Uri? whatsappLink(String phone, String message) {
  final p = internationalPhone(phone);
  if (p == null) return null;
  return Uri.https('wa.me', '/$p', {'text': message});
}

/// 1234567 → "1,234,567".
String groupThousands(int v) {
  final neg = v < 0;
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return neg ? '-$b' : b.toString();
}
