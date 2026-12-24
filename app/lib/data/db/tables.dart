// Drift table definitions. Every table follows the sync-ready checklist in
// docs/architecture/sync-ready.md; test/data/schema_checklist_test.dart
// enforces it. Column meanings are in docs/architecture/data-model.md.
import 'package:drift/drift.dart';

/// Columns every table has: ULID key, owning pharmacy, creating device and
/// UTC-millisecond timestamps.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  TextColumn get pharmacyId => text()();
  TextColumn get deviceId => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Extra columns for records that can be edited and deleted: a version counter
/// for "latest change wins" merging and a soft-delete marker.
mixin EditableColumns on SyncColumns {
  IntColumn get version => integer().withDefault(const Constant(1))();
  IntColumn get deletedAt => integer().nullable()();
}

// ---------------------------------------------------------------- catalogue

class Medicines extends Table with SyncColumns, EditableColumns {
  TextColumn get libraryRef => text().nullable()();
  TextColumn get tradeNameAr => text()();
  TextColumn get tradeNameEn => text()();
  TextColumn get scientificName => text()();
  TextColumn get strength => text()();
  TextColumn get form => text()();
  TextColumn get category => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get baseUnit => text()();
  IntColumn get minStockBase => integer().withDefault(const Constant(0))();
  IntColumn get priceIqd => integer()();
  IntColumn get officialPriceIqd => integer().nullable()();

  /// `library`, `manual` or `rule`.
  TextColumn get priceSource => text().withDefault(const Constant('manual'))();
  BoolColumn get prescriptionOnly =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get chronic => boolean().withDefault(const Constant(false))();
  BoolColumn get keepCold => boolean().withDefault(const Constant(false))();

  /// Added by quick add (F25, D19); true until scientific name, strength and
  /// form are filled. Incomplete medicines are left out of alternatives.
  BoolColumn get incomplete => boolean().withDefault(const Constant(false))();

  /// The library values the pharmacy last accepted or turned down, as JSON;
  /// a value that still equals its base was never edited (F13).
  TextColumn get libraryBase => text().nullable()();

  /// Came from the library, but the latest library no longer has it.
  BoolColumn get libraryRemoved =>
      boolean().withDefault(const Constant(false))();
}

/// More barcodes for a medicine, added when a scanned code is linked to it
/// (F25, D19). The main barcode stays on `medicines.barcode`.
class MedicineBarcodes extends Table with SyncColumns, EditableColumns {
  TextColumn get medicineId => text().references(Medicines, #id)();
  TextColumn get code => text()();
}

class Units extends Table with SyncColumns, EditableColumns {
  TextColumn get medicineId => text().references(Medicines, #id)();

  /// `box`, `strip` or `unit`.
  TextColumn get name => text()();
  IntColumn get basePerUnit => integer()();

  /// Overrides `basePerUnit × medicine.priceIqd` when set.
  IntColumn get priceIqd => integer().nullable()();
  BoolColumn get isDefaultSale =>
      boolean().withDefault(const Constant(false))();
}

@DataClassName('Batch')
class Batches extends Table with SyncColumns, EditableColumns {
  TextColumn get medicineId => text().references(Medicines, #id)();
  TextColumn get batchNo => text()();

  /// ISO date `YYYY-MM-DD`.
  TextColumn get expiryDate => text()();

  /// Real cost after bonus units.
  IntColumn get costPerBaseIqd => integer()();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
  TextColumn get purchaseLineId => text().nullable()();
}

// ---------------------------------------------------------------- parties

class Suppliers extends Table with SyncColumns, EditableColumns {
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();

  /// `wholesaler` (مذخر), `company` or `other`.
  TextColumn get kind => text().withDefault(const Constant('wholesaler'))();
  TextColumn get note => text().nullable()();
}

class Customers extends Table with SyncColumns, EditableColumns {
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  IntColumn get creditLimitIqd => integer().nullable()();
  BoolColumn get chronic => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
}

// ---------------------------------------------------------------- purchases

class Purchases extends Table with SyncColumns, EditableColumns {
  TextColumn get supplierId => text().references(Suppliers, #id)();
  TextColumn get invoiceNo => text()();
  TextColumn get invoiceDate => text()();

  /// `IQD` or `USD`.
  TextColumn get currency => text()();
  IntColumn get iqdPerUsdX100 => integer().nullable()();
  IntColumn get totalIqd => integer()();
}

class PurchaseLines extends Table with SyncColumns, EditableColumns {
  TextColumn get purchaseId => text().references(Purchases, #id)();
  TextColumn get medicineId => text().references(Medicines, #id)();
  TextColumn get unitId => text().references(Units, #id)();
  IntColumn get qty => integer()();
  IntColumn get bonusQty => integer().withDefault(const Constant(0))();

  /// In the invoice currency: dinars, or US cents.
  IntColumn get unitCost => integer()();
}

// ---------------------------------------------------------------- sales

class Sales extends Table with SyncColumns, EditableColumns {
  TextColumn get userId => text()();
  TextColumn get customerId => text().nullable().references(Customers, #id)();

  /// Per-device sequence with a device prefix, printed on the receipt.
  TextColumn get receiptNo => text()();

  /// `cash`, `account` or `card` (recorded only).
  TextColumn get payment => text()();
  IntColumn get totalIqd => integer()();
  IntColumn get discountIqd => integer().withDefault(const Constant(0))();

  /// `completed`, `returned` or `voided`.
  TextColumn get status => text().withDefault(const Constant('completed'))();
}

class SaleLines extends Table with SyncColumns, EditableColumns {
  TextColumn get saleId => text().references(Sales, #id)();
  TextColumn get batchId => text().references(Batches, #id)();
  TextColumn get unitId => text().references(Units, #id)();
  IntColumn get qty => integer()();
  IntColumn get unitPriceIqd => integer()();
}

// ---------------------------------------------------------------- movements

/// The single source of truth for stock and money. Append-only: no version,
/// no soft delete, never updated.
class Movements extends Table with SyncColumns {
  /// Increases by one per movement on each device; used for syncing.
  IntColumn get deviceSeq => integer()();
  TextColumn get kind => text()();
  TextColumn get batchId => text().nullable().references(Batches, #id)();
  TextColumn get partyType => text().nullable()();
  TextColumn get partyId => text().nullable()();

  /// Signed: negative leaves stock.
  IntColumn get qtyBase => integer().withDefault(const Constant(0))();

  /// Signed: positive increases what the party owes or is owed.
  IntColumn get amountIqd => integer().withDefault(const Constant(0))();
  TextColumn get refType => text()();
  TextColumn get refId => text()();
  TextColumn get userId => text()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {deviceId, deviceSeq},
  ];
}

// ---------------------------------------------------------------- payments

/// Money paid to a supplier or received from a customer (F09, F10). Each row
/// has one money movement (refType `payment`) that changes the balance.
class Payments extends Table with SyncColumns, EditableColumns {
  /// `supplier` or `customer`.
  TextColumn get partyType => text()();
  TextColumn get partyId => text()();

  /// Always positive; the movement carries the sign.
  IntColumn get amountIqd => integer()();

  /// `cash` or `transfer`. Only cash changes the drawer at the daily close.
  TextColumn get method => text().withDefault(const Constant('cash'))();
  TextColumn get note => text().nullable()();
  TextColumn get userId => text()();
}

/// One row per closed day (F11): the computed totals at close time, the cash
/// the owner counted and the difference.
class DayCloses extends Table with SyncColumns, EditableColumns {
  /// Local calendar date `YYYY-MM-DD`; one close per day and device.
  TextColumn get day => text()();
  IntColumn get expectedCashIqd => integer()();
  IntColumn get countedCashIqd => integer()();

  /// The computed totals as JSON, so a later change in the rules never
  /// changes a closed day.
  TextColumn get summary => text()();
  TextColumn get note => text().nullable()();
  TextColumn get userId => text()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {deviceId, day},
  ];
}

// ---------------------------------------------------------------- other

class Users extends Table with SyncColumns, EditableColumns {
  TextColumn get name => text()();

  /// Argon2id hash; set in M3 (issue #23).
  TextColumn get pinHash => text().nullable()();

  /// `owner` or `clerk`.
  TextColumn get role => text().withDefault(const Constant('owner'))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

class Expenses extends Table with SyncColumns, EditableColumns {
  /// `generator`, `rent`, `salary`, `electricity` or `other`.
  TextColumn get kind => text()();
  IntColumn get amountIqd => integer()();
  TextColumn get spentOn => text()();
  TextColumn get note => text().nullable()();

  /// Paid from the cash drawer, so it lowers the expected cash at close.
  BoolColumn get fromCash => boolean().withDefault(const Constant(true))();
  TextColumn get userId => text().withDefault(const Constant('owner'))();
}

class PriceRules extends Table with SyncColumns, EditableColumns {
  /// Medicine category this rule applies to; null for the default rule.
  TextColumn get category => text().nullable()();
  IntColumn get marginPercent => integer()();
  IntColumn get iqdPerUsdX100 => integer()();
  IntColumn get roundToIqd => integer().withDefault(const Constant(250))();
}

class InstructionTemplates extends Table with SyncColumns, EditableColumns {
  TextColumn get medicineId => text().nullable().references(Medicines, #id)();
  TextColumn get title => text()();
  TextColumn get dose => text()();

  /// Morning, noon, evening, night as a 4-character mask such as `1010`.
  TextColumn get timesMask => text().withDefault(const Constant('0000'))();

  /// `before`, `with`, `after` or `any`.
  TextColumn get food => text().withDefault(const Constant('any'))();
  IntColumn get durationDays => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
}

/// An order the pharmacy writes again and again (F08).
@DataClassName('OrderTemplateRow')
class OrderTemplates extends Table with SyncColumns, EditableColumns {
  TextColumn get name => text()();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
}

@DataClassName('OrderTemplateLineRow')
class OrderTemplateLines extends Table with SyncColumns, EditableColumns {
  TextColumn get templateId => text().references(OrderTemplates, #id)();

  /// Null when the line was typed by hand; then [itemText] holds it.
  TextColumn get medicineId => text().nullable().references(Medicines, #id)();
  TextColumn get itemText => text().nullable()();
  IntColumn get qty => integer()();

  /// `box`, `strip` or `unit`.
  TextColumn get unit => text()();
  IntColumn get position => integer()();
}

/// Who did what and when. Append-only, like movements.
class AuditLog extends Table with SyncColumns {
  TextColumn get userId => text()();
  TextColumn get action => text()();
  TextColumn get entityType => text().nullable()();
  TextColumn get entityId => text().nullable()();
  TextColumn get beforeValue => text().nullable()();
  TextColumn get afterValue => text().nullable()();
  TextColumn get note => text().nullable()();
}

class Settings extends Table with SyncColumns, EditableColumns {
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
}

class License extends Table with SyncColumns, EditableColumns {
  /// The installed activation code as entered.
  TextColumn get activationCode => text()();
  TextColumn get edition => text()();
  IntColumn get maxDevices => integer()();
  TextColumn get supportUntil => text()();
  TextColumn get pharmacyName => text()();
}

/// The two wrapped copies of the data key (docs/security/encryption.md).
class KeySlots extends Table with SyncColumns, EditableColumns {
  /// `owner` or `master`.
  TextColumn get slot => text().unique()();
  BlobColumn get wrappedKey => blob()();
  TextColumn get params => text().nullable()();
}

/// Sync cursors per peer or server. Empty in the offline edition.
class SyncState extends Table with SyncColumns, EditableColumns {
  TextColumn get peerId => text()();
  TextColumn get originDeviceId => text()();
  IntColumn get lastSeq => integer()();
}
