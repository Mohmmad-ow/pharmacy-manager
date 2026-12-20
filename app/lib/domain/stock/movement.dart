/// What caused a row in `movements`, the single source of truth for stock and
/// money. Movements are never updated or deleted; a mistake is corrected by a
/// new movement of kind [adjust].
enum MovementKind {
  sale,
  saleReturn('return'),
  purchase,
  bonus,
  adjust,
  expire,
  supplierPayment('supplier_payment'),
  customerPayment('customer_payment'),
  saleOnAccount('sale_on_account');

  const MovementKind([this._code]);
  final String? _code;

  /// Value stored in the database.
  String get code => _code ?? name;

  static MovementKind fromCode(String code) => values.firstWhere(
    (k) => k.code == code,
    orElse: () => throw FormatException('Unknown movement kind', code),
  );
}

/// Whose balance a money movement changes.
enum PartyType {
  supplier,
  customer;

  static PartyType fromCode(String code) => values.byName(code);
}

/// A movement to append. Stock movements set [batchId] and [qtyBase];
/// money movements set [partyType], [partyId] and [amountIqd].
class NewMovement {
  const NewMovement({
    required this.kind,
    required this.refType,
    required this.refId,
    required this.userId,
    this.batchId,
    this.qtyBase = 0,
    this.partyType,
    this.partyId,
    this.amountIqd = 0,
  }) : assert(
         (partyType == null) == (partyId == null),
         'partyType and partyId go together',
       );

  final MovementKind kind;

  /// Set for stock movements.
  final String? batchId;

  /// Signed: negative leaves stock.
  final int qtyBase;

  final PartyType? partyType;
  final String? partyId;

  /// Signed: positive increases what the party owes, or is owed.
  final int amountIqd;

  /// The sale, purchase or payment that caused it.
  final String refType;
  final String refId;

  final String userId;
}
