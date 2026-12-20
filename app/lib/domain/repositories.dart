/// Repository interfaces. The application layer depends only on these, so a
/// peer-sync or cloud adapter can be added later without touching screens or
/// rules (sync-ready rule 7). Implementations live in `lib/data/`.
library;

import 'audit/audit_entry.dart';
import 'catalogue/catalogue.dart';
import 'money/money.dart';
import 'purchasing/purchase.dart';
import 'sales/receipt.dart';
import 'sales/sale.dart';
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

/// A customer as shown in pickers. Full customer screens are M3 (F10).
class CustomerRef {
  const CustomerRef({required this.id, required this.name, this.phone});
  final String id;
  final String name;
  final String? phone;
}

/// A sale in the history list.
class SaleRecord {
  const SaleRecord({
    required this.id,
    required this.receiptNo,
    required this.at,
    required this.total,
    required this.payment,
    required this.status,
    required this.lineCount,
    this.customerName,
  });

  final String id;
  final String receiptNo;

  /// UTC.
  final DateTime at;
  final Iqd total;
  final PaymentMethod payment;

  /// `completed`, `returned` or `voided`.
  final String status;
  final int lineCount;
  final String? customerName;
}

/// One stored sale line: a sale unit taken from one batch.
class SaleLineRecord {
  const SaleLineRecord({
    required this.id,
    required this.medicineId,
    required this.nameAr,
    required this.nameEn,
    required this.strength,
    required this.unit,
    required this.batchId,
    required this.batchNo,
    required this.qty,
    required this.unitPrice,
    required this.returnedUnits,
  });

  final String id;
  final String medicineId;
  final String nameAr;
  final String nameEn;
  final String strength;
  final SaleUnit unit;
  final String batchId;
  final String batchNo;
  final int qty;
  final Iqd unitPrice;

  /// Units of this line already returned.
  final int returnedUnits;

  int get returnable => qty - returnedUnits;
}

class SaleDetail {
  const SaleDetail({
    required this.record,
    required this.subtotal,
    required this.discount,
    required this.lines,
    this.customerId,
  });

  final SaleRecord record;
  final Iqd subtotal;
  final Iqd discount;
  final String? customerId;
  final List<SaleLineRecord> lines;
}

/// The sales counter, sale history and returns (F03, F04).
abstract interface class SalesRepository {
  /// The medicine with exactly this barcode, for keyboard-wedge scanners.
  Future<MedicineSummary?> findByBarcode(
    String barcode, {
    required DateTime today,
  });

  /// In-stock medicines with the same scientific name, strength and form.
  Future<List<MedicineSummary>> alternatives(
    String medicineId, {
    required DateTime today,
  });

  /// Saves the sale in one transaction: the sale, one line per batch
  /// touched, stock movements and, on account, the customer's balance.
  /// Throws [InsufficientStock] and saves nothing when stock is short.
  Future<String> commit(
    SaleDraft draft, {
    required String userId,
    required DateTime today,
  });

  Future<ReceiptData> receipt(String saleId);

  /// Newest first. [query] matches the receipt number.
  Stream<List<SaleRecord>> watchSales({String query = '', int limit = 200});

  Future<SaleDetail?> sale(String saleId);
  Future<SaleDetail?> findByReceipt(String receiptNo);

  /// Returns [units] (sale line ID → units) to the batches they came from
  /// and refunds in cash or to the customer's account. Returns the refund.
  Future<Iqd> returnLines(
    String saleId,
    Map<String, int> units, {
    required bool toAccount,
    required String userId,
    String? note,
  });

  Future<List<CustomerRef>> customers();
  Future<CustomerRef> addCustomer(String name, {String? phone});

  /// What the customer owes, in dinars.
  Future<Iqd> customerBalance(String customerId);
}

/// A medicine on the exchange-rate repricing screen (F05).
class RepriceItem {
  const RepriceItem({
    required this.medicineId,
    required this.nameAr,
    required this.nameEn,
    required this.strength,
    required this.oldPrice,
    required this.suggested,
    required this.boughtInUsd,
  });

  final String medicineId;
  final String nameAr;
  final String nameEn;
  final String strength;

  /// Per base unit.
  final Iqd oldPrice;
  final Iqd suggested;

  /// The last purchase of this medicine was a dollar invoice.
  final bool boughtInUsd;
}

/// Exchange rate and repricing (F05).
abstract interface class PricingRepository {
  /// The rate prices were last set at: the saved rate, else the rate of the
  /// latest dollar invoice.
  Future<ExchangeRate?> currentRate();

  /// Every medicine with its price moved from [from] to [to] and rounded
  /// (to [roundTo] dinars when given).
  Future<List<RepriceItem>> candidates(
    ExchangeRate from,
    ExchangeRate to, {
    int? roundTo,
  });

  /// Saves the new rate and the accepted prices (medicine ID → price per
  /// base unit). Every change is written to the audit log.
  Future<void> apply(
    ExchangeRate from,
    ExchangeRate to,
    Map<String, Iqd> prices, {
    required String userId,
  });
}
