/// Repository interfaces. The application layer depends only on these, so a
/// peer-sync or cloud adapter can be added later without touching screens or
/// rules (sync-ready rule 7). Implementations live in `lib/data/`.
library;

import 'accounts/accounts.dart';
import 'audit/audit_entry.dart';
import 'catalogue/catalogue.dart';
import 'close/day_close.dart';
import 'labels/instruction.dart';
import 'library/library.dart';
import 'money/money.dart';
import 'purchasing/purchase.dart';
import 'sales/quick_sale.dart';
import 'sales/receipt.dart';
import 'sales/sale.dart';
import 'stock/movement.dart';
import 'stock/orders.dart';
import 'stock/quantity.dart';
import 'stock/reports.dart';
import 'users/users.dart';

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
  /// With a [limit], a search gives the best matches: names starting with it
  /// come first.
  Stream<List<MedicineSummary>> watchMedicines({
    String query = '',
    StockFilter filter = StockFilter.all,
    String? category,
    int? limit,
    required DateTime today,
  });

  /// The medicines with these [ids], in the same order. Missing and deleted
  /// ones are left out.
  Future<List<MedicineSummary>> medicinesById(List<String> ids);

  /// Sellable medicines for the counter's buttons: the most sold of the last
  /// 90 days, filled up with everyday medicines while sales are few.
  Future<List<CommonItem>> commonItems({
    required DateTime today,
    int limit = 12,
  });

  /// Batches of a medicine, earliest expiry first. With [inStockOnly] false,
  /// finished batches are included.
  Future<List<BatchSummary>> batches(
    String medicineId, {
    bool inStockOnly = false,
  });

  Future<List<String>> categories();
  Future<List<SupplierRef>> suppliers();

  /// Adds a supplier from the purchase screen.
  Future<SupplierRef> addSupplier(String name, {String? phone});

  /// Adds a medicine from name, pack price, pack size and barcode, marked
  /// incomplete (F25). Returns its ID.
  Future<String> quickAdd(QuickMedicine q, {required String userId});

  /// Remembers [code] as another barcode of the medicine, so it is found
  /// next time (D19). Does nothing if the medicine already has it.
  Future<void> linkBarcode(
    String medicineId,
    String code, {
    required String userId,
  });

  /// The medicine whose main or linked barcode is [code].
  Future<MedicineSummary?> findByCode(String code, {required DateTime today});

  /// How many medicines still need details, for the Today screen.
  Stream<int> watchNeedsDetailsCount();
}

/// The pharmacy's medicines that come from the medicine library (F13, D19).
abstract interface class LibraryRepository {
  /// The pharmacy's medicine that came from library item [libraryId].
  Future<String?> medicineFor(String libraryId);

  /// Adds [item] with the pharmacy's own [packPrice] and minimum stock.
  /// [scannedCode] is linked too. Returns the medicine's ID; throws a
  /// [StateError] when a barcode already belongs to another medicine.
  Future<String> add(
    LibraryItem item, {
    required Iqd packPrice,
    int minPacks = 0,
    String? scannedCode,
    required String userId,
  });

  /// Applies a new library: takes values the pharmacy never edited, completes
  /// quick-added medicines found by barcode, and marks removed ones.
  Future<LibraryMergeResult> merge(
    List<LibraryItem> items, {
    required String userId,
  });

  /// Values where the pharmacy's edit and the library's change differ.
  Future<List<LibraryDifference>> differences(List<LibraryItem> items);

  /// Medicines the latest library no longer has; they stay in the pharmacy.
  Future<List<({String id, String nameAr, String nameEn})>> removed();

  /// Settles [differences]: takes the library's values or keeps the
  /// pharmacy's. A kept value is not asked about again until the library
  /// changes it once more.
  Future<void> resolve(
    List<LibraryDifference> differences, {
    required bool takeLibrary,
    required String userId,
  });
}

/// Instruction label templates (F14).
abstract interface class InstructionRepository {
  /// Named templates, not tied to a medicine.
  Future<List<Instruction>> templates();

  /// The saved default of one medicine.
  Future<Instruction?> forMedicine(String medicineId);

  /// Saves a template, or a medicine's default (replacing the old one).
  Future<String> save(Instruction instruction);
  Future<void> delete(String id);
}

/// Order templates (F08).
abstract interface class OrderRepository {
  /// By name, with the medicines' stock as it is now.
  Future<List<OrderTemplate>> templates();

  /// Creates or replaces a template; returns its ID.
  Future<String> save(OrderTemplate template);
  Future<void> delete(String id);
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

  /// Medicines below their minimum, the closest to running out first.
  Future<List<ReorderItem>> reorder();
}

/// A customer as shown in pickers.
class CustomerRef {
  const CustomerRef({
    required this.id,
    required this.name,
    this.phone,
    this.creditLimit,
  });
  final String id;
  final String name;
  final String? phone;
  final Iqd? creditLimit;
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

/// Supplier and customer balances, statements and payments (F09, F10).
abstract interface class AccountsRepository {
  /// Everyone of [type], biggest balance first; [query] matches name or phone.
  Stream<List<PartySummary>> watchParties(PartyType type, {String query = ''});

  Future<PartySummary?> party(PartyType type, String id);

  /// Creates or updates a supplier or customer; returns the ID.
  Future<String> saveParty(PartyDraft d, {required String userId});

  /// Every balance change, oldest first, with the running balance.
  Future<List<StatementEntry>> statement(PartyType type, String id);

  /// Records money paid to a supplier or received from a customer. The
  /// balance goes down by [amount]. Returns the payment ID.
  Future<String> recordPayment(
    PartyType type,
    String partyId,
    Iqd amount, {
    PayMethod method = PayMethod.cash,
    String? note,
    required String userId,
  });
}

/// Expenses and the daily close (F11).
abstract interface class DayCloseRepository {
  Future<String> addExpense(ExpenseDraft d, {required String userId});
  Future<void> deleteExpense(String id, {required String userId});
  Stream<List<ExpenseRecord>> watchExpenses(DateTime day);

  /// The day's totals, computed now from the stored records.
  Future<DaySummary> summary(DateTime day);

  /// [summary], recomputed whenever sales, movements, payments or expenses
  /// change.
  Stream<DaySummary> watchSummary(DateTime day);

  Future<DayCloseRecord?> closeOf(DateTime day);

  /// Closes [day] on this device with the cash the owner counted. The totals
  /// are frozen in the record. Throws [StateError] if it is already closed.
  Future<DayCloseRecord> close(
    DateTime day,
    Iqd counted, {
    String? note,
    required String userId,
  });

  /// Newest first.
  Future<List<DayCloseRecord>> recentCloses({int limit = 30});
}

/// Users, PINs and the optional roles (F12).
abstract interface class UserRepository {
  /// False in single-user mode, the default (D5).
  Future<bool> rolesEnabled();

  Future<List<AppUser>> users({bool includeInactive = false});

  /// Switches roles on with the owner's name and PIN.
  Future<AppUser> enableRoles({
    required String ownerName,
    required String ownerPin,
  });

  /// Back to single-user mode. Users are kept for the history.
  Future<void> disableRoles({required String userId});

  Future<AppUser> addUser(
    String name,
    Role role,
    String pin, {
    required String userId,
  });

  Future<void> setPin(String id, String pin, {required String userId});
  Future<void> setActive(String id, bool active, {required String userId});

  /// The user when [pin] is right, else null.
  Future<AppUser?> signIn(String id, String pin);
}
