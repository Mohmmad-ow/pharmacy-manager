/// What kind of action an audit log entry records (D10, F17).
enum AuditAction {
  priceChange('price_change'),
  exchangeRateChange('rate_change'),
  saleVoided('sale_voided'),
  saleReturned('sale_returned'),
  stockAdjusted('stock_adjusted'),
  backupRestored('backup_restored'),
  roleChange('role_change'),
  userChange('user_change'),
  libraryMerge('library_merge'),
  recordConflict('record_conflict');

  const AuditAction(this.code);

  /// Value stored in the database.
  final String code;

  static AuditAction fromCode(String code) => values.firstWhere(
    (a) => a.code == code,
    orElse: () => throw FormatException('Unknown audit action', code),
  );
}

/// One audit log entry. Entries are written once and never edited.
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.userId,
    required this.at,
    this.entityType,
    this.entityId,
    this.before,
    this.after,
    this.note,
  });

  final String id;
  final AuditAction action;
  final String userId;
  final DateTime at;

  /// The table and row the action was about, if any (e.g. `medicines`, ID).
  final String? entityType;
  final String? entityId;

  /// Values before and after, as short JSON or plain text.
  final String? before;
  final String? after;

  /// Free text, such as the reason for voiding a sale.
  final String? note;
}
