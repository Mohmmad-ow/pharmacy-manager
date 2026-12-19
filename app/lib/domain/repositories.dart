/// Repository interfaces. The application layer depends only on these, so a
/// peer-sync or cloud adapter can be added later without touching screens or
/// rules (sync-ready rule 7). Implementations live in `lib/data/`.
library;

import 'audit/audit_entry.dart';
import 'money/money.dart';
import 'stock/movement.dart';
import 'stock/quantity.dart';

/// Appends stock and money movements. There is no update or delete.
abstract interface class MovementRepository {
  /// Appends [movements] in one transaction and returns their IDs.
  /// Each gets the next `device_seq` for this device.
  Future<List<String>> append(List<NewMovement> movements);

  Future<Quantity> batchStock(String batchId);
  Future<Quantity> medicineStock(String medicineId);
  Future<Iqd> partyBalance(PartyType type, String partyId);
}

/// Writes and reads the audit log. Entries cannot be edited or deleted.
abstract interface class AuditLogRepository {
  Future<AuditEntry> record({
    required AuditAction action,
    required String userId,
    String? entityType,
    String? entityId,
    String? before,
    String? after,
    String? note,
  });

  /// Newest first.
  Future<List<AuditEntry>> list({
    AuditAction? action,
    String? userId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  });
}

/// Simple key/value settings for this pharmacy and device.
abstract interface class SettingsRepository {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}
