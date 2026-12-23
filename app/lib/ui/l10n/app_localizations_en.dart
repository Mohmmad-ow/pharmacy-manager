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
      'Network printers (Wi-Fi or cable) work now. Bluetooth printers come next. This choice stays on this device.';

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
  String get pinMismatch => 'The two PINs are not the same';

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
  String get activate => 'Activate';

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

  @override
  String get activationTitle => 'Activate Pharmacy Manager';

  @override
  String get activationHint =>
      'Send this device code to us by phone or WhatsApp. You will get an activation code back.';

  @override
  String get activationCode => 'Activation code';

  @override
  String get activationCodeHint =>
      'Paste it as you received it; dashes and spaces do not matter.';

  @override
  String get activationOtherDevice =>
      'This code was made for another device. Send us the device code shown above.';

  @override
  String get activationBadCode =>
      'This code is not valid. Check that it was copied whole.';

  @override
  String get activationUnreadable =>
      'This does not look like an activation code.';

  @override
  String get tryDemo => 'Try the demo';

  @override
  String setupTitle(String name) {
    return 'Welcome, $name';
  }

  @override
  String get setupChoose =>
      'Is this a new pharmacy on this app, or are you moving from another device?';

  @override
  String get setupNew => 'Start a new pharmacy';

  @override
  String get setupRestore => 'Restore from a backup';

  @override
  String get setupOwnerTitle => 'Owner PIN';

  @override
  String get ownerPinHint =>
      'This PIN opens the pharmacy\'s data each morning. Choose 6 to 8 digits that only you know.';

  @override
  String get secureExistingTitle => 'Protect your data';

  @override
  String get secureExistingHint =>
      'Your data is kept. From now on it opens with a PIN.';

  @override
  String get pharmacyName => 'Pharmacy name';

  @override
  String get pharmacyNameRequired => 'Enter the pharmacy name';

  @override
  String get ownerPin => 'Owner PIN';

  @override
  String get newOwnerPin => 'New owner PIN';

  @override
  String get pinAgain => 'PIN again';

  @override
  String get ownerPinRule => 'The PIN must be 6 to 8 digits';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get backupPasswordTitle => 'Backup password';

  @override
  String get backupPasswordHint =>
      'Backups open with this password on any device. Use at least 8 characters, write it on paper and keep it away from the device.';

  @override
  String get backupPassword => 'Backup password';

  @override
  String get passwordAgain => 'Password again';

  @override
  String get backupPasswordRule => 'Use at least 8 characters';

  @override
  String get passwordMismatch => 'The two passwords are not the same';

  @override
  String get backupPasswordWrote => 'I wrote the backup password on paper';

  @override
  String get backupPasswordWriteDown =>
      'Write the password down first, then tick the box';

  @override
  String get masterKeyNotice =>
      'Good to know: the app maker holds a recovery key that can open your data if you forget your PIN and password. It is used only for recovery and support, with your permission.';

  @override
  String get finishSetup => 'Finish';

  @override
  String get working => 'Working…';

  @override
  String get restoreTitle => 'Restore from a backup';

  @override
  String get restoreHint =>
      'Choose a backup file (.phbk), for example from a USB stick or a WhatsApp download.';

  @override
  String get backupFile => 'Backup file';

  @override
  String get chooseBackupFile => 'Choose the backup file';

  @override
  String get chooseAnother => 'Choose another file';

  @override
  String backupMadeOn(String date, String time) {
    return 'Backup made on $date at $time';
  }

  @override
  String get useRecoveryKey => 'I have a recovery key instead of the password';

  @override
  String get recoveryKey => 'Recovery key';

  @override
  String get restoreNewPin => 'Choose the owner PIN for this device.';

  @override
  String get recoveryNewPassword => 'Choose a new backup password.';

  @override
  String get restoreNow => 'Restore';

  @override
  String get restoreDamaged => 'This file is not a backup, or it is damaged.';

  @override
  String get restoreNewerApp =>
      'This backup was made by a newer version of the app. Update the app first.';

  @override
  String get restoreNeedsRecovery =>
      'This backup has no password. Use a recovery key.';

  @override
  String get backupPasswordWrong => 'Wrong backup password';

  @override
  String get recoveryKeyWrong => 'This recovery key does not open the data';

  @override
  String get unlockHint => 'Enter the owner PIN to open the pharmacy\'s data.';

  @override
  String get unlock => 'Open';

  @override
  String get pinWrong => 'Wrong PIN';

  @override
  String get pinWaitBeforeRetry => 'Too many wrong PINs. Wait 30 seconds.';

  @override
  String get forgotPin => 'Forgot the PIN?';

  @override
  String get recoveryHint =>
      'Send this recovery request to the app maker by WhatsApp. You will get a recovery key back. Your data then gets a new key and a new PIN.';

  @override
  String get recoverData => 'Recover';

  @override
  String get securityTitle => 'Security';

  @override
  String get changeOwnerPin => 'Change owner PIN';

  @override
  String get changeBackupPassword => 'Change backup password';

  @override
  String get currentPin => 'Current PIN';

  @override
  String get secretChanged => 'Saved';

  @override
  String get lockNow => 'Lock now';

  @override
  String get restoreFromBackup => 'Restore from a backup';

  @override
  String get restoreReplaceWarning =>
      'Restoring replaces all data on this device with the backup. The current data is kept aside until the next restore.';

  @override
  String get saveBackupCopy => 'Save a copy';

  @override
  String get backupCopySaved => 'Copy saved';

  @override
  String get backupReminder =>
      'No backup copy has left this device for over a week. Save one to a USB stick or send it to yourself.';

  @override
  String get demoBanner =>
      'Demo: made-up data. Nothing here is saved to a real pharmacy.';

  @override
  String get exitDemo => 'Leave the demo';

  @override
  String get logo => 'Logo';

  @override
  String get chooseLogo => 'Choose a logo';

  @override
  String get westernDigits => 'Western digits (123)';

  @override
  String get removeLogo => 'Remove the logo';

  @override
  String get logoUnreadable =>
      'This picture could not be read. Use a PNG or JPG file.';

  @override
  String get recoverySheet => 'Recovery sheet';

  @override
  String get recoverySheetHint =>
      'Save the recovery sheet, print it, and write the password on it by hand. The file itself does not contain the password.';

  @override
  String get recoverySheetSave => 'Save the recovery sheet';

  @override
  String get recoverySheetDevice => 'Device code:';

  @override
  String get recoverySheetKeep =>
      'Keep this page in a safe place away from the device. Anyone with the password and a backup file can open the pharmacy\'s data.';

  @override
  String get recoverySheetHow => 'If the device breaks or is lost';

  @override
  String get recoverySheetStep1 =>
      'Install the app on the new device and send us its device code to get a new activation code.';

  @override
  String get recoverySheetStep2 =>
      'Choose \"Restore from a backup\" and pick the newest .phbk file.';

  @override
  String get recoverySheetStep3 => 'Enter the backup password from this page.';

  @override
  String get recoverySheetLost =>
      'Lost the password? Contact the app maker, who can send a recovery key.';

  @override
  String get setupPrinterTitle => 'Receipt printer';

  @override
  String get setupPrinterHint =>
      'Everything is saved. Try the printer now, or set it up later in Settings.';

  @override
  String get openApp => 'Open the app';

  @override
  String get medicineLibrary => 'Medicine library';

  @override
  String get noLibrary => 'No medicine library yet';

  @override
  String get noLibraryHint =>
      'Load the library file you received, for example from a USB stick. Then new medicines come with their details filled in.';

  @override
  String libraryVersion(String version, String count) {
    return 'Version $version · $count medicines';
  }

  @override
  String get libraryLoadFile => 'Load from file';

  @override
  String get libraryCheckOnline => 'Check the internet';

  @override
  String get librarySupportEnded =>
      'Support has ended, so internet updates are off. Everything else keeps working.';

  @override
  String get libraryUpToDate => 'You have the latest library';

  @override
  String libraryLoaded(String updated, String differences) {
    return 'Library loaded. Medicines updated: $updated. To review: $differences.';
  }

  @override
  String get libraryUnreadable =>
      'This is not a library file, or it is damaged.';

  @override
  String get libraryBadSignature =>
      'This file did not come from us, or it was changed. It was not loaded.';

  @override
  String get libraryNewerFormat =>
      'This library needs a newer version of the app.';

  @override
  String get libraryOlder => 'This library is older than the one you have.';

  @override
  String get libraryOffline =>
      'Could not check for updates. Try again when online, or load a file.';

  @override
  String differencesTitle(String count) {
    return 'To review ($count)';
  }

  @override
  String get differencesHint =>
      'You edited these values and the library changed them too. Yours stay until you choose.';

  @override
  String get mineValue => 'Yours';

  @override
  String get libraryValue => 'Library';

  @override
  String get keepMine => 'Keep mine';

  @override
  String get takeLibrary => 'Take the library\'s';

  @override
  String get keepAllMine => 'Keep all mine';

  @override
  String get takeAllLibrary => 'Take all from the library';

  @override
  String resolveAllConfirm(String count) {
    return 'This settles all $count differences at once.';
  }

  @override
  String get officialPriceUnit => 'Official price (one unit)';

  @override
  String get addFromLibrary => 'Add from the library';

  @override
  String get librarySearch => 'Name, scientific name or barcode';

  @override
  String get notInLibraryQuickAdd => 'Not here: quick add';

  @override
  String get alreadyInStockList =>
      'This medicine is already in your stock list';

  @override
  String get packPriceRequired => 'Enter the pack price';

  @override
  String get minPacksInvalid => 'Enter the minimum as a whole number of packs';

  @override
  String get minPacks => 'Minimum stock, in packs (optional)';

  @override
  String referencePrice(String price) {
    return 'Reference price: $price';
  }

  @override
  String get instructionLabel => 'Instruction label';

  @override
  String get quickTemplates => 'Quick templates';

  @override
  String get onceDaily => 'Once a day';

  @override
  String get twiceDailyAfterFood => 'Twice a day after food';

  @override
  String get threeTimesDaily => 'Three times a day';

  @override
  String get patientOptional => 'Patient name (optional)';

  @override
  String get dose => 'Dose';

  @override
  String get doseHint => 'As the pharmacist writes it';

  @override
  String get timeMorning => 'Morning';

  @override
  String get timeNoon => 'Noon';

  @override
  String get timeEvening => 'Evening';

  @override
  String get timeNight => 'Night';

  @override
  String get foodAny => 'Food: not stated';

  @override
  String get foodBefore => 'Before food';

  @override
  String get foodWith => 'With food';

  @override
  String get foodAfter => 'After food';

  @override
  String get durationDays => 'Number of days (optional)';

  @override
  String forDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'For $n days',
      one: 'For 1 day',
    );
    return '$_temp0';
  }

  @override
  String get labelEmpty => 'Write a dose, a time or a note first';

  @override
  String get saveAsMedicineDefault => 'Save for this medicine';

  @override
  String get saveAsTemplate => 'Save as template';

  @override
  String get templateName => 'Template name';

  @override
  String deleteTemplateConfirm(String title) {
    return 'Delete the template \"$title\"?';
  }

  @override
  String get labelForWhich => 'Label for which medicine?';

  @override
  String get demoPrintMark => 'DEMO · not a real receipt';

  @override
  String get supportFile => 'Support file';

  @override
  String get supportFileHint =>
      'This is everything in the file. It has versions and errors, but no customers, prices or sales. Send it only to the app maker.';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String notInLibraryTitle(String count) {
    return 'No longer in the library ($count)';
  }

  @override
  String get notInLibraryHint => 'They stay in your stock list as they are.';

  @override
  String get printerHelpWindows =>
      'USB and Bluetooth: install or pair the printer in Windows first, then choose it here. This choice stays on this computer.';

  @override
  String get printerInstalled => 'USB, Bluetooth or shared';

  @override
  String get printerNetwork => 'Network (Wi-Fi or cable)';

  @override
  String get printerChoose => 'Receipt printer in Windows';

  @override
  String get printerRefresh => 'Look again';

  @override
  String get printerNoneInstalled => 'Windows has no printers installed';

  @override
  String get printerOffline =>
      'The printer is off or not connected. Check it, then print again.';

  @override
  String get printerPaper =>
      'Check the printer\'s paper and cover, then print again.';

  @override
  String get printerGone =>
      'Windows no longer has this printer. Choose it again in Settings.';

  @override
  String get printerRefused =>
      'Windows could not send this to the printer. Print again, or restart the printer.';

  @override
  String get scanWithCamera => 'Scan with the camera';

  @override
  String get scanLight => 'Light';

  @override
  String get scanAimPack => 'Hold the barcode on the pack inside the frame';

  @override
  String get scanAimQr => 'Hold the activation QR code inside the frame';

  @override
  String get cameraDenied =>
      'The camera is not allowed for this app. Allow it in the device\'s settings, then try again.';

  @override
  String get cameraInUse =>
      'Another app is using the camera. Close it, then try again.';

  @override
  String get cameraMissing =>
      'No camera was found on this device. Type the code instead.';

  @override
  String get cameraFailed =>
      'The camera stopped working. Try again, or type the code instead.';

  @override
  String get scanRetry => 'Try again';

  @override
  String get navSalesShort => 'Sales';

  @override
  String get navStockShort => 'Stock';

  @override
  String get navMore => 'More';

  @override
  String get cartNone => 'The cart is empty';

  @override
  String get undo => 'Undo';

  @override
  String get cartCleared => 'Cart cleared';

  @override
  String get quickAddChoice =>
      'Name, price and pack size. Complete the rest later.';

  @override
  String get addMedicineChoice => 'All details: units, barcode, minimum stock.';

  @override
  String get needsAttention => 'Needs attention';

  @override
  String get allGood => 'Nothing needs attention right now';

  @override
  String get startSale => 'New sale';

  @override
  String get chooseDate => 'Choose a date';

  @override
  String get dateTime => 'Date';

  @override
  String lineRemoved(String name) {
    return 'Removed $name';
  }

  @override
  String attentionReorder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count medicines are low or out of stock',
      one: '1 medicine is low or out of stock',
    );
    return '$_temp0';
  }

  @override
  String attentionExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count batches expire within 30 days',
      one: '1 batch expires within 30 days',
    );
    return '$_temp0';
  }

  @override
  String attentionExpired(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expired batches are still in stock',
      one: '1 expired batch is still in stock',
    );
    return '$_temp0';
  }

  @override
  String get saleStatus => 'Status';

  @override
  String get mostSold => 'Most sold';

  @override
  String get commonItems => 'Common items';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get changeDue => 'Change to return';

  @override
  String get cashMissing => 'Still missing';

  @override
  String get newOrder => 'New order';

  @override
  String get orderTemplates => 'Order templates';

  @override
  String get orderTemplatesHint =>
      'Save an order you write often and open it again whenever you need it.';

  @override
  String get addTemplate => 'Add template';

  @override
  String get customizeOrder => 'Customize';

  @override
  String get runningLow => 'Running low';

  @override
  String get addItems => 'Add items';

  @override
  String get itemsSearchHint => 'Search, or type anything';

  @override
  String get orderNoLines => 'No items in this order yet';

  @override
  String get orderEmptyHint =>
      'Tick medicines from the list, or type anything that is not on it.';

  @override
  String get saveTemplateAction => 'Save template';

  @override
  String get templateNameNeeded => 'Give the template a name';

  @override
  String get orderTemplateSaved => 'Template saved';

  @override
  String get leaveOrderConfirm =>
      'Leave without saving? The changes to this order will be lost.';

  @override
  String get leave => 'Leave';

  @override
  String addTyped(String text) {
    return 'Add \"$text\" as written';
  }

  @override
  String addSelected(int count) {
    return 'Add ($count)';
  }

  @override
  String lowInTemplate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count running low',
      one: '1 running low',
    );
    return '$_temp0';
  }
}
