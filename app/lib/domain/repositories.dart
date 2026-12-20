/// Repository interfaces. The application layer depends only on these, so a
/// peer-sync or cloud adapter can be added later without touching screens or
/// rules (sync-ready rule 7). Implementations live in `lib/data/`.
library;

import 'audit/audit_entry.dart';
import 'catalogue/catalogue.dart';
import 'money/money.dart';
import 'purchasing/purchase.dart';
import 'stock/movement.dart';
import 'stock/quantity.dart';
import 'stock/reports.dart';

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

/// A supplier as shown in pickers.
class SupplierRef {
  const SupplierRef({required this.id, required this.name, this.phone});
  final String id;
  final String name;
  final String? phone;
}

/// A medicine's sale unit with its stored ID.
class StoredUnit {
  const StoredUnit({required this.id, required this.draft});
  final String id;
  final UnitDraft draft;
}

/// Medicines, units and their batches (F06).
abstract interface class CatalogueRepository {
  /// Creates or updates a medicine and its units; returns its ID.
  /// A price change is recorded in the audit log.
  Future<String> saveMedicine(MedicineDraft draft, {required String userId});

  /// Hides a medicine from lists. Its history stays.
  Future<void> deleteMedicine(String id, {required String userId});

  Future<MedicineDraft?> medicine(String id);
  Future<List<StoredUnit>> units(String medicineId);

  /// Medicines matching [query] (Arabic or English name, scientific name or
  /// barcode) and [filter], refreshed whenever stock or the catalogue changes.
  Stream<List<MedicineSummary>> watchMedicines({
    String query = '',
    StockFilter filter = StockFilter.all,
    String? category,
    required DateTime today,
  });

  /// Batches of a medicine, earliest expiry first. With [inStockOnly] false,
  /// finished batches are included.
  Future<List<BatchSummary>> batches(
    String medicineId, {
    bool inStockOnly = false,
  });

  Future<List<String>> categories();
  Future<List<SupplierRef>> suppliers();

  /// Adds a supplier from the purchase screen; full supplier screens are M3.
  Future<SupplierRef> addSupplier(String name, {String? phone});
}

/// Receiving supplier invoices (F06).
abstract interface class PurchaseRepository {
  /// Saves the invoice, creates or tops up batches, appends stock movements
  /// for paid and bonus units and one supplier money movement. All or nothing.
  Future<String> receive(PurchaseDraft draft, {required String userId});
}

/// Expiry and reorder lists (F07, F08).
abstract interface class StockReportRepository {
  Future<List<ExpiryItem>> expiring(
    ExpiryWindow window, {
    required DateTime today,
  });

  /// Writes off what is left of a batch (movement kind `expire`).
  Future<void> writeOff(String batchId, {required String userId, String? note});

  Future<List<ReorderItem>> reorder();
}
