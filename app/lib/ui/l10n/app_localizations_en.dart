// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pharmacy Manager';

  @override
  String get navToday => 'Today';

  @override
  String get navSell => 'Sell';

  @override
  String get navStock => 'Medicines & stock';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navSettings => 'Settings';

  @override
  String get foundationTitle => 'Foundations are ready';

  @override
  String get foundationBody =>
      'Encrypted database, movements and audit log are in place. Screens arrive in the next milestones.';

  @override
  String get databaseEncrypted => 'Database encrypted';

  @override
  String get language => 'Language';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get largeText => 'Large text';

  @override
  String get navReceive => 'Receive stock';

  @override
  String get navExpiry => 'Expiry list';

  @override
  String get navReorder => 'Reorder list';

  @override
  String get comingLater => 'This screen arrives in a later milestone.';

  @override
  String get pharmacyNameDefault => 'My pharmacy';

  @override
  String errorGeneric(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get startupFailed => 'The database could not be opened';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get saved => 'Saved';

  @override
  String get required => 'Required';

  @override
  String get invalidNumber => 'Enter a number';

  @override
  String get share => 'Share';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get close => 'Close';

  @override
  String get searchHint => 'Search…';

  @override
  String get unitBox => 'box';

  @override
  String get unitStrip => 'strip';

  @override
  String get unitUnit => 'unit';

  @override
  String stockBoxesPlus(String boxes, String unit, String rest, String base) {
    return '$boxes $unit + $rest $base';
  }

  @override
  String stockPlain(String qty, String base) {
    return '$qty $base';
  }

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'today',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'expired $count days ago',
      one: 'expired 1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get searchMedicines => 'Search by name, scientific name or barcode';

  @override
  String get filterAll => 'All';

  @override
  String get filterLow => 'Low';

  @override
  String get filterOut => 'Out of stock';

  @override
  String get filterExpiring => 'Expiring in 90 days';

  @override
  String get allCategories => 'All categories';

  @override
  String get addMedicine => 'Add medicine';

  @override
  String get editMedicine => 'Edit medicine';

  @override
  String get noMedicines => 'No medicines yet';

  @override
  String get noMedicinesHint =>
      'Add a medicine, then receive a supplier invoice to add stock.';

  @override
  String get noResults => 'Nothing matches';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get lowStock => 'Low';

  @override
  String medicinesCount(int count) {
    return '$count medicines';
  }

  @override
  String get sectionNames => 'Names';

  @override
  String get sectionStockPrice => 'Stock and price';

  @override
  String get sectionFlags => 'Details';

  @override
  String get tradeNameAr => 'Trade name (Arabic)';

  @override
  String get tradeNameEn => 'Trade name (English)';

  @override
  String get scientificName => 'Scientific name';

  @override
  String get strength => 'Strength';

  @override
  String get dosageForm => 'Form';

  @override
  String get category => 'Category';

  @override
  String get barcode => 'Barcode';

  @override
  String get baseUnit => 'Base unit (e.g. tablet, ml)';

  @override
  String get minStock => 'Minimum stock, in base units';

  @override
  String get sellingPrice => 'Selling price per base unit (IQD)';

  @override
  String get officialPrice => 'Official price per base unit (optional)';

  @override
  String get prescriptionOnly => 'Prescription only';

  @override
  String get chronic => 'Chronic medicine';

  @override
  String get keepCold => 'Keep cold';

  @override
  String get saleUnits => 'Sale units';

  @override
  String get addUnit => 'Add unit';

  @override
  String get basePerUnit => 'Base units in one';

  @override
  String get unitPrice => 'Price (optional)';

  @override
  String get defaultSale => 'Default at the counter';

  @override
  String deleteMedicineConfirm(String name) {
    return 'Delete $name? Its history stays in the records.';
  }

  @override
  String get problemNameRequired => 'Enter a trade name in Arabic or English';

  @override
  String get problemScientificRequired => 'Enter the scientific name';

  @override
  String get problemBaseUnitRequired => 'Enter the base unit';

  @override
  String get problemPriceNegative => 'Price cannot be negative';

  @override
  String get problemMinStockNegative => 'Minimum cannot be negative';

  @override
  String get problemUnitRequired => 'Add at least one sale unit';

  @override
  String get problemUnitSize => 'Each unit must hold at least one base unit';

  @override
  String get problemUnitDuplicate => 'Use each unit type once';

  @override
  String get problemUnitDefault => 'Choose one default unit';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabBatches => 'Batches';

  @override
  String get tabUnits => 'Units';

  @override
  String get inStock => 'In stock';

  @override
  String get nearestExpiry => 'Nearest expiry';

  @override
  String get price => 'Price';

  @override
  String pricePerBase(String price, String base) {
    return '$price per $base';
  }

  @override
  String get batchNo => 'Batch no.';

  @override
  String get expiry => 'Expiry';

  @override
  String get supplier => 'Supplier';

  @override
  String get costPerBase => 'Cost per base unit';

  @override
  String get quantity => 'Quantity';

  @override
  String get noBatches => 'No batches yet. Receive an invoice to add stock.';

  @override
  String get showFinished => 'Show finished batches';

  @override
  String get addSupplier => 'New supplier';

  @override
  String get supplierName => 'Supplier name';

  @override
  String get phone => 'Phone';

  @override
  String get invoiceNo => 'Invoice no.';

  @override
  String get invoiceDate => 'Invoice date';

  @override
  String get currency => 'Currency';

  @override
  String get currencyIqd => 'Dinar';

  @override
  String get currencyUsd => 'Dollar';

  @override
  String get exchangeRate => 'Dinars per dollar';

  @override
  String get items => 'Items';

  @override
  String get addLine => 'Add item';

  @override
  String get medicine => 'Medicine';

  @override
  String get unit => 'Unit';

  @override
  String get qty => 'Qty';

  @override
  String get bonus => 'Bonus';

  @override
  String get unitCostIqd => 'Unit cost (IQD)';

  @override
  String get unitCostUsd => 'Unit cost (\$)';

  @override
  String realCost(String cost, String base) {
    return 'Real cost $cost per $base';
  }

  @override
  String get invoiceTotal => 'Invoice total';

  @override
  String baseReceived(String qty) {
    return 'Received $qty';
  }

  @override
  String get saveInvoice => 'Save invoice';

  @override
  String get invoiceSaved => 'Invoice saved. Stock updated.';

  @override
  String get pickMedicine => 'Choose a medicine';

  @override
  String get removeLine => 'Remove item';

  @override
  String get problemSupplier => 'Choose a supplier';

  @override
  String get problemInvoiceNo => 'Enter the invoice number';

  @override
  String get problemRate => 'Enter the dollar rate';

  @override
  String get problemNoLines => 'Add at least one item';

  @override
  String get problemQty => 'Quantity must be more than zero';

  @override
  String get problemBonus => 'Bonus cannot be negative';

  @override
  String get problemCost => 'Cost cannot be negative';

  @override
  String get problemBatch => 'Enter the batch number';

  @override
  String get problemExpired => 'Expiry must be after today';

  @override
  String get problemMedicine => 'Choose a medicine for every item';

  @override
  String get tab30 => '30 days';

  @override
  String get tab60 => '60 days';

  @override
  String get tab90 => '90 days';

  @override
  String get tabExpired => 'Expired';

  @override
  String get costAtRisk => 'Cost at risk';

  @override
  String get batchesCount => 'Batches';

  @override
  String get writeOff => 'Write off';

  @override
  String writeOffConfirm(String qty, String name, String batch) {
    return 'Write off $qty of $name (batch $batch)? It is recorded in the audit log.';
  }

  @override
  String get writtenOff => 'Written off';

  @override
  String get noExpiring => 'Nothing expires in this period';

  @override
  String expiryShareTitle(String period) {
    return 'Expiry list · $period';
  }

  @override
  String get noReorder => 'Everything is above its minimum';

  @override
  String get noSupplier => 'No supplier yet';

  @override
  String stockOfMin(String stock, String min) {
    return '$stock of minimum $min';
  }

  @override
  String get orderQty => 'Order';

  @override
  String get sendOrder => 'Send order';

  @override
  String get orderMessage => 'Order message';

  @override
  String get navSales => 'Sales & returns';

  @override
  String get sellSearchHint => 'Search or scan a barcode';

  @override
  String get cart => 'Cart';

  @override
  String get cartEmpty =>
      'Search for a medicine or scan its barcode to start a sale';

  @override
  String barcodeNotFound(String code) {
    return 'No medicine has barcode $code';
  }

  @override
  String get alternatives => 'Alternatives';

  @override
  String get noAlternatives => 'No alternative in stock';

  @override
  String get showAlternatives => 'Show alternatives';

  @override
  String get swapLine => 'Swap for an alternative';

  @override
  String get batchAuto => 'First to expire';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get discount => 'Discount';

  @override
  String get total => 'Total';

  @override
  String get payment => 'Payment';

  @override
  String get payCash => 'Cash';

  @override
  String get payAccount => 'On account';

  @override
  String get payCard => 'Card';

  @override
  String get customer => 'Customer';

  @override
  String get chooseCustomer => 'Choose a customer';

  @override
  String get addCustomer => 'New customer';

  @override
  String get customerName => 'Customer name';

  @override
  String get completeSale => 'Complete sale';

  @override
  String get clearCart => 'Clear';

  @override
  String saleSaved(String receipt) {
    return 'Sale $receipt saved';
  }

  @override
  String aboveOfficial(String price) {
    return 'Above the official price ($price)';
  }

  @override
  String get aboveOfficialConfirm =>
      'Some items are priced above the official price. Sell anyway?';

  @override
  String get sellAnyway => 'Sell anyway';

  @override
  String notEnoughStock(String name, String available) {
    return 'Not enough $name: $available available';
  }

  @override
  String availableQty(String qty) {
    return '$qty available';
  }

  @override
  String get problemDiscount =>
      'Discount must be between zero and the subtotal';

  @override
  String get problemCustomer => 'Choose a customer for a sale on account';

  @override
  String get saleUnitPrice => 'Unit price';

  @override
  String get receipt => 'Receipt';

  @override
  String get receiptNo => 'Receipt no.';

  @override
  String get print => 'Print';

  @override
  String get reprint => 'Print again';

  @override
  String get printed => 'Sent to the printer';

  @override
  String printFailed(String error) {
    return 'Could not print: $error';
  }

  @override
  String get printerNotSet => 'No printer is set up yet. Add one in Settings.';

  @override
  String get clerk => 'Clerk';

  @override
  String get owner => 'Owner';

  @override
  String get balanceOwed => 'Balance owed';

  @override
  String get receiptThanks => 'Thank you. Get well soon.';

  @override
  String get newSale => 'New sale';

  @override
  String get salesEmpty => 'No sales yet';

  @override
  String get searchReceipt => 'Search by receipt number';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusReturned => 'Returned';

  @override
  String get statusVoided => 'Voided';

  @override
  String get returnItems => 'Return items';

  @override
  String returnedOf(String returned, String qty) {
    return '$returned of $qty returned';
  }

  @override
  String get refundTo => 'Refund to';

  @override
  String get refundAccount => 'Customer account';

  @override
  String get refundAmount => 'Refund';

  @override
  String get confirmReturn => 'Confirm return';

  @override
  String returnSaved(String amount) {
    return 'Returned. Refund $amount';
  }

  @override
  String get nothingToReturn => 'Choose what to return';

  @override
  String get returnNote => 'Note (optional)';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get printerSettings => 'Receipt printer';

  @override
  String get printerHost => 'Printer IP address';

  @override
  String get printerPort => 'Port';

  @override
  String get paperWidth => 'Paper width';

  @override
  String get paper58 => '58 mm';

  @override
  String get paper80 => '80 mm';

  @override
  String get testPrint => 'Print a test page';

  @override
  String get testPageTitle => 'Test page';

  @override
  String get printerHelp =>
      'Network printers (Wi-Fi or cable) work now. Bluetooth and USB printers come next.';

  @override
  String get ratesTitle => 'Dollar rate and prices';

  @override
  String get ratesHelp =>
      'When the dollar moves, prices of imported items move with it. Review the suggested prices, untick any you want to keep, then apply.';

  @override
  String get oldRate => 'Rate prices were set at';

  @override
  String get newRate => 'New rate';

  @override
  String get suggestPrices => 'Suggest prices';

  @override
  String get onlyUsd => 'Only items bought in dollars';

  @override
  String get oldPrice => 'Old price';

  @override
  String get newPrice => 'New price';

  @override
  String applyPrices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apply $count prices',
      one: 'Apply 1 price',
      zero: 'Apply',
    );
    return '$_temp0';
  }

  @override
  String get pricesApplied => 'Prices updated';

  @override
  String get boughtInUsd => 'Bought in dollars';

  @override
  String get openRates => 'Change the dollar rate';

  @override
  String get navClose => 'Expenses & close';

  @override
  String get todaySales => 'Sales today';

  @override
  String salesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales',
      one: '1 sale',
    );
    return '$_temp0';
  }

  @override
  String get expectedCash => 'Expected cash';

  @override
  String get needsDetails => 'Needs details';

  @override
  String needsDetailsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count medicines need details',
      one: '1 medicine needs details',
    );
    return '$_temp0';
  }

  @override
  String get needsDetailsHint =>
      'Added quickly. Fill the scientific name, strength and form.';

  @override
  String get noNeedsDetails => 'Every medicine has its details';

  @override
  String get dayClosed => 'Day closed';

  @override
  String get dayOpen => 'Day not closed yet';

  @override
  String get customersOwe => 'Customers owe';

  @override
  String get owedToSuppliers => 'Owed to suppliers';

  @override
  String get tabSuppliers => 'Suppliers';

  @override
  String get tabCustomers => 'Customers';

  @override
  String get searchParties => 'Search by name or phone';

  @override
  String get noSuppliers => 'No suppliers yet';

  @override
  String get noCustomers => 'No customers yet';

  @override
  String get balance => 'Balance';

  @override
  String get settled => 'Settled';

  @override
  String get inCredit => 'In credit';

  @override
  String lastPaymentOn(String date) {
    return 'Last payment $date';
  }

  @override
  String get noPayments => 'No payments yet';

  @override
  String get editDetails => 'Edit details';

  @override
  String get supplierKind => 'Type';

  @override
  String get kindWholesaler => 'Wholesaler';

  @override
  String get kindCompany => 'Company';

  @override
  String get kindOther => 'Other';

  @override
  String get creditLimit => 'Credit limit';

  @override
  String get creditLimitHint => 'Leave empty for no limit';

  @override
  String get note => 'Note';

  @override
  String get name => 'Name';

  @override
  String get paySupplier => 'Pay supplier';

  @override
  String get receivePayment => 'Receive payment';

  @override
  String get amount => 'Amount';

  @override
  String get methodCash => 'Cash';

  @override
  String get methodTransfer => 'Transfer';

  @override
  String get paymentSaved => 'Payment recorded';

  @override
  String get statement => 'Statement';

  @override
  String get noStatement => 'No activity yet';

  @override
  String stPurchase(String ref) {
    return 'Invoice $ref';
  }

  @override
  String stSaleOnAccount(String ref) {
    return 'Sale $ref on account';
  }

  @override
  String stReturned(String ref) {
    return 'Return $ref';
  }

  @override
  String get stPayment => 'Payment';

  @override
  String get stAdjust => 'Adjustment';

  @override
  String get sendReminder => 'WhatsApp reminder';

  @override
  String get noPhone => 'Add a phone number first';

  @override
  String get whatsappFailed => 'WhatsApp could not be opened';

  @override
  String get overLimit => 'Over credit limit';

  @override
  String creditLimitConfirm(String name, String amount, String limit) {
    return '$name will owe $amount, above the credit limit of $limit. Sell on account anyway?';
  }

  @override
  String get problemAmount => 'Enter an amount above zero';

  @override
  String get problemName => 'Enter a name';

  @override
  String get expenses => 'Expenses';

  @override
  String get addExpense => 'Add expense';

  @override
  String get noExpenses => 'No expenses today';

  @override
  String get expRent => 'Rent';

  @override
  String get expSalary => 'Salaries';

  @override
  String get expGenerator => 'Generator';

  @override
  String get expElectricity => 'Electricity';

  @override
  String get expOther => 'Other';

  @override
  String get fromCash => 'Paid from the drawer';

  @override
  String get salesCash => 'Cash sales';

  @override
  String get salesAccount => 'Sales on account';

  @override
  String get salesCard => 'Card sales';

  @override
  String get refundsLabel => 'Refunds';

  @override
  String get customerPayments => 'Received from customers';

  @override
  String get supplierPayments => 'Paid to suppliers';

  @override
  String get netSales => 'Net sales';

  @override
  String get costOfGoods => 'Cost of goods';

  @override
  String get grossProfit => 'Gross profit';

  @override
  String get netProfit => 'Net profit';

  @override
  String get countedCash => 'Counted cash';

  @override
  String get difference => 'Difference';

  @override
  String get closeDay => 'Close the day';

  @override
  String closeDayConfirm(String date, String amount) {
    return 'Close $date with $amount counted? The totals are kept as they are now.';
  }

  @override
  String dayClosedAt(String time) {
    return 'Closed at $time';
  }

  @override
  String get closeSaved => 'Day closed';

  @override
  String get recentCloses => 'Recent closes';

  @override
  String get cashOver => 'Over';

  @override
  String get cashShort => 'Short';

  @override
  String get dayTotals => 'Totals';

  @override
  String get cashDrawer => 'Cash drawer';

  @override
  String get usersRoles => 'Users and roles';

  @override
  String get rolesOffHint =>
      'One user. Switch on to add clerks with their own PIN.';

  @override
  String get enableRoles => 'Switch on roles';

  @override
  String get disableRoles => 'Switch off roles';

  @override
  String get disableRolesConfirm =>
      'Switch off roles? Everyone will work as the owner without a PIN.';

  @override
  String get ownerName => 'Owner name';

  @override
  String get pin => 'PIN';

  @override
  String get pinRepeat => 'Repeat PIN';

  @override
  String get pinHint => '4 to 8 digits';

  @override
  String get pinMismatch => 'The PINs do not match';

  @override
  String get wrongPin => 'Wrong PIN';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleClerk => 'Clerk';

  @override
  String get addUser => 'Add user';

  @override
  String get changePin => 'Change PIN';

  @override
  String get deactivate => 'Switch off';

  @override
  String get activate => 'Switch on';

  @override
  String get inactive => 'Off';

  @override
  String get switchUser => 'Switch user';

  @override
  String get whoIsWorking => 'Who is working?';

  @override
  String enterPin(String name) {
    return 'PIN for $name';
  }

  @override
  String get signIn => 'Sign in';

  @override
  String get ownerOnly => 'Only the owner can do this';

  @override
  String get quickAdd => 'Quick add';

  @override
  String get quickAddHint => 'Fill the rest later from the Needs details list.';

  @override
  String get packPrice => 'Pack price';

  @override
  String get packSize => 'Units in pack';

  @override
  String get packSizeHint => '1 means sold whole';

  @override
  String get medicineAdded => 'Medicine added';

  @override
  String unknownCode(String code) {
    return 'Barcode $code is not in the list';
  }

  @override
  String get unknownCodeHint =>
      'Add it as a new medicine or link it to one you have. It will be found next time.';

  @override
  String get addNewMedicine => 'Add new medicine';

  @override
  String get linkToExisting => 'Link to existing';

  @override
  String codeLinked(String name) {
    return 'Barcode linked to $name';
  }

  @override
  String get codeInUse => 'This barcode belongs to another medicine';

  @override
  String get scanHint => 'Scan or type a barcode';

  @override
  String get scanFilled => 'Filled from the pack code';

  @override
  String get packsOnHand => 'Packs on hand';

  @override
  String get packsOnHandHint => 'Optional. Lets you sell it straight away.';

  @override
  String get costPerPack => 'Cost per pack';

  @override
  String get costPerPackHint =>
      'Leave empty if unknown; the pack price is used.';

  @override
  String get problemExpiryRequired =>
      'Choose the expiry date of the packs on hand';

  @override
  String get closeSavedBackup => 'Day closed. Backup saved.';

  @override
  String get closeSavedBackupFailed =>
      'Day closed, but the backup failed. Try Back up now in Settings.';

  @override
  String get backupTitle => 'Backups';

  @override
  String get backupNone =>
      'No backup yet. One is saved each time you close the day.';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupFailed => 'The backup failed';

  @override
  String backupLast(String when) {
    return 'Last backup: $when';
  }

  @override
  String backupKept(String count) {
    return 'The last $count are kept on this device.';
  }
}
