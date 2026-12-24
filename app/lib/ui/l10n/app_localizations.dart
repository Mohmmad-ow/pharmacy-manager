import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Manager'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get navSell;

  /// No description provided for @navStock.
  ///
  /// In en, this message translates to:
  /// **'Medicines & stock'**
  String get navStock;

  /// No description provided for @navAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get navAccounts;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @foundationTitle.
  ///
  /// In en, this message translates to:
  /// **'Foundations are ready'**
  String get foundationTitle;

  /// No description provided for @foundationBody.
  ///
  /// In en, this message translates to:
  /// **'Encrypted database, movements and audit log are in place. Screens arrive in the next milestones.'**
  String get foundationBody;

  /// No description provided for @databaseEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Database encrypted'**
  String get databaseEncrypted;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @largeText.
  ///
  /// In en, this message translates to:
  /// **'Large text'**
  String get largeText;

  /// No description provided for @navReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive stock'**
  String get navReceive;

  /// No description provided for @navExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry list'**
  String get navExpiry;

  /// No description provided for @navReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder list'**
  String get navReorder;

  /// No description provided for @comingLater.
  ///
  /// In en, this message translates to:
  /// **'This screen arrives in a later milestone.'**
  String get comingLater;

  /// No description provided for @pharmacyNameDefault.
  ///
  /// In en, this message translates to:
  /// **'My pharmacy'**
  String get pharmacyNameDefault;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {error}'**
  String errorGeneric(String error);

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'The database could not be opened'**
  String get startupFailed;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get invalidNumber;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search…'**
  String get searchHint;

  /// No description provided for @unitBox.
  ///
  /// In en, this message translates to:
  /// **'box'**
  String get unitBox;

  /// No description provided for @unitStrip.
  ///
  /// In en, this message translates to:
  /// **'strip'**
  String get unitStrip;

  /// No description provided for @unitUnit.
  ///
  /// In en, this message translates to:
  /// **'unit'**
  String get unitUnit;

  /// No description provided for @stockBoxesPlus.
  ///
  /// In en, this message translates to:
  /// **'{boxes} {unit} + {rest} {base}'**
  String stockBoxesPlus(String boxes, String unit, String rest, String base);

  /// No description provided for @stockPlain.
  ///
  /// In en, this message translates to:
  /// **'{qty} {base}'**
  String stockPlain(String qty, String base);

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{today} =1{1 day left} other{{count} days left}}'**
  String daysLeft(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{expired 1 day ago} other{expired {count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @searchMedicines.
  ///
  /// In en, this message translates to:
  /// **'Search by name, scientific name or barcode'**
  String get searchMedicines;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get filterLow;

  /// No description provided for @filterOut.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get filterOut;

  /// No description provided for @filterExpiring.
  ///
  /// In en, this message translates to:
  /// **'Expiring in 90 days'**
  String get filterExpiring;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @addMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add medicine'**
  String get addMedicine;

  /// No description provided for @editMedicine.
  ///
  /// In en, this message translates to:
  /// **'Edit medicine'**
  String get editMedicine;

  /// No description provided for @noMedicines.
  ///
  /// In en, this message translates to:
  /// **'No medicines yet'**
  String get noMedicines;

  /// No description provided for @noMedicinesHint.
  ///
  /// In en, this message translates to:
  /// **'Add a medicine, then receive a supplier invoice to add stock.'**
  String get noMedicinesHint;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get noResults;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get lowStock;

  /// No description provided for @medicinesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} medicines'**
  String medicinesCount(int count);

  /// No description provided for @sectionNames.
  ///
  /// In en, this message translates to:
  /// **'Names'**
  String get sectionNames;

  /// No description provided for @sectionStockPrice.
  ///
  /// In en, this message translates to:
  /// **'Stock and price'**
  String get sectionStockPrice;

  /// No description provided for @sectionFlags.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get sectionFlags;

  /// No description provided for @tradeNameAr.
  ///
  /// In en, this message translates to:
  /// **'Trade name (Arabic)'**
  String get tradeNameAr;

  /// No description provided for @tradeNameEn.
  ///
  /// In en, this message translates to:
  /// **'Trade name (English)'**
  String get tradeNameEn;

  /// No description provided for @scientificName.
  ///
  /// In en, this message translates to:
  /// **'Scientific name'**
  String get scientificName;

  /// No description provided for @strength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get strength;

  /// No description provided for @dosageForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get dosageForm;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @baseUnit.
  ///
  /// In en, this message translates to:
  /// **'Base unit (e.g. tablet, ml)'**
  String get baseUnit;

  /// No description provided for @minStock.
  ///
  /// In en, this message translates to:
  /// **'Minimum stock, in base units'**
  String get minStock;

  /// No description provided for @sellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price per base unit (IQD)'**
  String get sellingPrice;

  /// No description provided for @officialPrice.
  ///
  /// In en, this message translates to:
  /// **'Official price per base unit (optional)'**
  String get officialPrice;

  /// No description provided for @prescriptionOnly.
  ///
  /// In en, this message translates to:
  /// **'Prescription only'**
  String get prescriptionOnly;

  /// No description provided for @chronic.
  ///
  /// In en, this message translates to:
  /// **'Chronic medicine'**
  String get chronic;

  /// No description provided for @keepCold.
  ///
  /// In en, this message translates to:
  /// **'Keep cold'**
  String get keepCold;

  /// No description provided for @saleUnits.
  ///
  /// In en, this message translates to:
  /// **'Sale units'**
  String get saleUnits;

  /// No description provided for @addUnit.
  ///
  /// In en, this message translates to:
  /// **'Add unit'**
  String get addUnit;

  /// No description provided for @basePerUnit.
  ///
  /// In en, this message translates to:
  /// **'Base units in one'**
  String get basePerUnit;

  /// No description provided for @unitPrice.
  ///
  /// In en, this message translates to:
  /// **'Price (optional)'**
  String get unitPrice;

  /// No description provided for @defaultSale.
  ///
  /// In en, this message translates to:
  /// **'Default at the counter'**
  String get defaultSale;

  /// No description provided for @deleteMedicineConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? Its history stays in the records.'**
  String deleteMedicineConfirm(String name);

  /// No description provided for @problemNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a trade name in Arabic or English'**
  String get problemNameRequired;

  /// No description provided for @problemScientificRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the scientific name'**
  String get problemScientificRequired;

  /// No description provided for @problemBaseUnitRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the base unit'**
  String get problemBaseUnitRequired;

  /// No description provided for @problemPriceNegative.
  ///
  /// In en, this message translates to:
  /// **'Price cannot be negative'**
  String get problemPriceNegative;

  /// No description provided for @problemMinStockNegative.
  ///
  /// In en, this message translates to:
  /// **'Minimum cannot be negative'**
  String get problemMinStockNegative;

  /// No description provided for @problemUnitRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one sale unit'**
  String get problemUnitRequired;

  /// No description provided for @problemUnitSize.
  ///
  /// In en, this message translates to:
  /// **'Each unit must hold at least one base unit'**
  String get problemUnitSize;

  /// No description provided for @problemUnitDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Use each unit type once'**
  String get problemUnitDuplicate;

  /// No description provided for @problemUnitDefault.
  ///
  /// In en, this message translates to:
  /// **'Choose one default unit'**
  String get problemUnitDefault;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// No description provided for @tabBatches.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get tabBatches;

  /// No description provided for @tabUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get tabUnits;

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// No description provided for @nearestExpiry.
  ///
  /// In en, this message translates to:
  /// **'Nearest expiry'**
  String get nearestExpiry;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @pricePerBase.
  ///
  /// In en, this message translates to:
  /// **'{price} per {base}'**
  String pricePerBase(String price, String base);

  /// No description provided for @batchNo.
  ///
  /// In en, this message translates to:
  /// **'Batch no.'**
  String get batchNo;

  /// No description provided for @expiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get expiry;

  /// No description provided for @supplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplier;

  /// No description provided for @costPerBase.
  ///
  /// In en, this message translates to:
  /// **'Cost per base unit'**
  String get costPerBase;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @noBatches.
  ///
  /// In en, this message translates to:
  /// **'No batches yet. Receive an invoice to add stock.'**
  String get noBatches;

  /// No description provided for @showFinished.
  ///
  /// In en, this message translates to:
  /// **'Show finished batches'**
  String get showFinished;

  /// No description provided for @addSupplier.
  ///
  /// In en, this message translates to:
  /// **'New supplier'**
  String get addSupplier;

  /// No description provided for @supplierName.
  ///
  /// In en, this message translates to:
  /// **'Supplier name'**
  String get supplierName;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @invoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice no.'**
  String get invoiceNo;

  /// No description provided for @invoiceDate.
  ///
  /// In en, this message translates to:
  /// **'Invoice date'**
  String get invoiceDate;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @currencyIqd.
  ///
  /// In en, this message translates to:
  /// **'Dinar'**
  String get currencyIqd;

  /// No description provided for @currencyUsd.
  ///
  /// In en, this message translates to:
  /// **'Dollar'**
  String get currencyUsd;

  /// No description provided for @exchangeRate.
  ///
  /// In en, this message translates to:
  /// **'Dinars per dollar'**
  String get exchangeRate;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @addLine.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addLine;

  /// No description provided for @medicine.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get medicine;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qty;

  /// No description provided for @bonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get bonus;

  /// No description provided for @unitCostIqd.
  ///
  /// In en, this message translates to:
  /// **'Unit cost (IQD)'**
  String get unitCostIqd;

  /// No description provided for @unitCostUsd.
  ///
  /// In en, this message translates to:
  /// **'Unit cost (\$)'**
  String get unitCostUsd;

  /// No description provided for @realCost.
  ///
  /// In en, this message translates to:
  /// **'Real cost {cost} per {base}'**
  String realCost(String cost, String base);

  /// No description provided for @invoiceTotal.
  ///
  /// In en, this message translates to:
  /// **'Invoice total'**
  String get invoiceTotal;

  /// No description provided for @baseReceived.
  ///
  /// In en, this message translates to:
  /// **'Received {qty}'**
  String baseReceived(String qty);

  /// No description provided for @saveInvoice.
  ///
  /// In en, this message translates to:
  /// **'Save invoice'**
  String get saveInvoice;

  /// No description provided for @invoiceSaved.
  ///
  /// In en, this message translates to:
  /// **'Invoice saved. Stock updated.'**
  String get invoiceSaved;

  /// No description provided for @pickMedicine.
  ///
  /// In en, this message translates to:
  /// **'Choose a medicine'**
  String get pickMedicine;

  /// No description provided for @removeLine.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeLine;

  /// No description provided for @problemSupplier.
  ///
  /// In en, this message translates to:
  /// **'Choose a supplier'**
  String get problemSupplier;

  /// No description provided for @problemInvoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Enter the invoice number'**
  String get problemInvoiceNo;

  /// No description provided for @problemRate.
  ///
  /// In en, this message translates to:
  /// **'Enter the dollar rate'**
  String get problemRate;

  /// No description provided for @problemNoLines.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item'**
  String get problemNoLines;

  /// No description provided for @problemQty.
  ///
  /// In en, this message translates to:
  /// **'Quantity must be more than zero'**
  String get problemQty;

  /// No description provided for @problemBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus cannot be negative'**
  String get problemBonus;

  /// No description provided for @problemCost.
  ///
  /// In en, this message translates to:
  /// **'Cost cannot be negative'**
  String get problemCost;

  /// No description provided for @problemBatch.
  ///
  /// In en, this message translates to:
  /// **'Enter the batch number'**
  String get problemBatch;

  /// No description provided for @problemExpired.
  ///
  /// In en, this message translates to:
  /// **'Expiry must be after today'**
  String get problemExpired;

  /// No description provided for @problemMedicine.
  ///
  /// In en, this message translates to:
  /// **'Choose a medicine for every item'**
  String get problemMedicine;

  /// No description provided for @tab30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get tab30;

  /// No description provided for @tab60.
  ///
  /// In en, this message translates to:
  /// **'60 days'**
  String get tab60;

  /// No description provided for @tab90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get tab90;

  /// No description provided for @tabExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get tabExpired;

  /// No description provided for @costAtRisk.
  ///
  /// In en, this message translates to:
  /// **'Cost at risk'**
  String get costAtRisk;

  /// No description provided for @batchesCount.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get batchesCount;

  /// No description provided for @writeOff.
  ///
  /// In en, this message translates to:
  /// **'Write off'**
  String get writeOff;

  /// No description provided for @writeOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Write off {qty} of {name} (batch {batch})? It is recorded in the audit log.'**
  String writeOffConfirm(String qty, String name, String batch);

  /// No description provided for @writtenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get writtenOff;

  /// No description provided for @noExpiring.
  ///
  /// In en, this message translates to:
  /// **'Nothing expires in this period'**
  String get noExpiring;

  /// No description provided for @expiryShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry list · {period}'**
  String expiryShareTitle(String period);

  /// No description provided for @noReorder.
  ///
  /// In en, this message translates to:
  /// **'Everything is above its minimum'**
  String get noReorder;

  /// No description provided for @noSupplier.
  ///
  /// In en, this message translates to:
  /// **'No supplier yet'**
  String get noSupplier;

  /// No description provided for @stockOfMin.
  ///
  /// In en, this message translates to:
  /// **'{stock} of minimum {min}'**
  String stockOfMin(String stock, String min);

  /// No description provided for @orderQty.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderQty;

  /// No description provided for @sendOrder.
  ///
  /// In en, this message translates to:
  /// **'Send order'**
  String get sendOrder;

  /// No description provided for @orderMessage.
  ///
  /// In en, this message translates to:
  /// **'Order message'**
  String get orderMessage;

  /// No description provided for @navSales.
  ///
  /// In en, this message translates to:
  /// **'Sales & returns'**
  String get navSales;

  /// No description provided for @sellSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search or scan a barcode'**
  String get sellSearchHint;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @cartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Search for a medicine or scan its barcode to start a sale'**
  String get cartEmpty;

  /// No description provided for @barcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No medicine has barcode {code}'**
  String barcodeNotFound(String code);

  /// No description provided for @alternatives.
  ///
  /// In en, this message translates to:
  /// **'Alternatives'**
  String get alternatives;

  /// No description provided for @noAlternatives.
  ///
  /// In en, this message translates to:
  /// **'No alternative in stock'**
  String get noAlternatives;

  /// No description provided for @showAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Show alternatives'**
  String get showAlternatives;

  /// No description provided for @swapLine.
  ///
  /// In en, this message translates to:
  /// **'Swap for an alternative'**
  String get swapLine;

  /// No description provided for @batchAuto.
  ///
  /// In en, this message translates to:
  /// **'First to expire'**
  String get batchAuto;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @payCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// No description provided for @payAccount.
  ///
  /// In en, this message translates to:
  /// **'On account'**
  String get payAccount;

  /// No description provided for @payCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get payCard;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @chooseCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get chooseCustomer;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get addCustomer;

  /// No description provided for @customerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerName;

  /// No description provided for @completeSale.
  ///
  /// In en, this message translates to:
  /// **'Complete sale'**
  String get completeSale;

  /// No description provided for @clearCart.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearCart;

  /// No description provided for @saleSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale {receipt} saved'**
  String saleSaved(String receipt);

  /// No description provided for @aboveOfficial.
  ///
  /// In en, this message translates to:
  /// **'Above the official price ({price})'**
  String aboveOfficial(String price);

  /// No description provided for @aboveOfficialConfirm.
  ///
  /// In en, this message translates to:
  /// **'Some items are priced above the official price. Sell anyway?'**
  String get aboveOfficialConfirm;

  /// No description provided for @sellAnyway.
  ///
  /// In en, this message translates to:
  /// **'Sell anyway'**
  String get sellAnyway;

  /// No description provided for @notEnoughStock.
  ///
  /// In en, this message translates to:
  /// **'Not enough {name}: {available} available'**
  String notEnoughStock(String name, String available);

  /// No description provided for @availableQty.
  ///
  /// In en, this message translates to:
  /// **'{qty} available'**
  String availableQty(String qty);

  /// No description provided for @problemDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount must be between zero and the subtotal'**
  String get problemDiscount;

  /// No description provided for @problemCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer for a sale on account'**
  String get problemCustomer;

  /// No description provided for @saleUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get saleUnitPrice;

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @receiptNo.
  ///
  /// In en, this message translates to:
  /// **'Receipt no.'**
  String get receiptNo;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @reprint.
  ///
  /// In en, this message translates to:
  /// **'Print again'**
  String get reprint;

  /// No description provided for @printed.
  ///
  /// In en, this message translates to:
  /// **'Sent to the printer'**
  String get printed;

  /// No description provided for @printFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not print: {error}'**
  String printFailed(String error);

  /// No description provided for @printerNotSet.
  ///
  /// In en, this message translates to:
  /// **'No printer is set up yet. Add one in Settings.'**
  String get printerNotSet;

  /// No description provided for @clerk.
  ///
  /// In en, this message translates to:
  /// **'Clerk'**
  String get clerk;

  /// No description provided for @owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner;

  /// No description provided for @balanceOwed.
  ///
  /// In en, this message translates to:
  /// **'Balance owed'**
  String get balanceOwed;

  /// No description provided for @receiptThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Get well soon.'**
  String get receiptThanks;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSale;

  /// No description provided for @salesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sales yet'**
  String get salesEmpty;

  /// No description provided for @searchReceipt.
  ///
  /// In en, this message translates to:
  /// **'Search by receipt number'**
  String get searchReceipt;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get statusReturned;

  /// No description provided for @statusVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get statusVoided;

  /// No description provided for @returnItems.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get returnItems;

  /// No description provided for @returnedOf.
  ///
  /// In en, this message translates to:
  /// **'{returned} of {qty} returned'**
  String returnedOf(String returned, String qty);

  /// No description provided for @refundTo.
  ///
  /// In en, this message translates to:
  /// **'Refund to'**
  String get refundTo;

  /// No description provided for @refundAccount.
  ///
  /// In en, this message translates to:
  /// **'Customer account'**
  String get refundAccount;

  /// No description provided for @refundAmount.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refundAmount;

  /// No description provided for @confirmReturn.
  ///
  /// In en, this message translates to:
  /// **'Confirm return'**
  String get confirmReturn;

  /// No description provided for @returnSaved.
  ///
  /// In en, this message translates to:
  /// **'Returned. Refund {amount}'**
  String returnSaved(String amount);

  /// No description provided for @nothingToReturn.
  ///
  /// In en, this message translates to:
  /// **'Choose what to return'**
  String get nothingToReturn;

  /// No description provided for @returnNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get returnNote;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsCount(int count);

  /// No description provided for @printerSettings.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get printerSettings;

  /// No description provided for @printerHost.
  ///
  /// In en, this message translates to:
  /// **'Printer IP address'**
  String get printerHost;

  /// No description provided for @printerPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get printerPort;

  /// No description provided for @paperWidth.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get paperWidth;

  /// No description provided for @paper58.
  ///
  /// In en, this message translates to:
  /// **'58 mm'**
  String get paper58;

  /// No description provided for @paper80.
  ///
  /// In en, this message translates to:
  /// **'80 mm'**
  String get paper80;

  /// No description provided for @testPrint.
  ///
  /// In en, this message translates to:
  /// **'Print a test page'**
  String get testPrint;

  /// No description provided for @testPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Test page'**
  String get testPageTitle;

  /// No description provided for @printerHelp.
  ///
  /// In en, this message translates to:
  /// **'Network printers (Wi-Fi or cable) work now. Bluetooth printers come next. This choice stays on this device.'**
  String get printerHelp;

  /// No description provided for @ratesTitle.
  ///
  /// In en, this message translates to:
  /// **'Dollar rate and prices'**
  String get ratesTitle;

  /// No description provided for @ratesHelp.
  ///
  /// In en, this message translates to:
  /// **'When the dollar moves, prices of imported items move with it. Review the suggested prices, untick any you want to keep, then apply.'**
  String get ratesHelp;

  /// No description provided for @oldRate.
  ///
  /// In en, this message translates to:
  /// **'Rate prices were set at'**
  String get oldRate;

  /// No description provided for @newRate.
  ///
  /// In en, this message translates to:
  /// **'New rate'**
  String get newRate;

  /// No description provided for @suggestPrices.
  ///
  /// In en, this message translates to:
  /// **'Suggest prices'**
  String get suggestPrices;

  /// No description provided for @onlyUsd.
  ///
  /// In en, this message translates to:
  /// **'Only items bought in dollars'**
  String get onlyUsd;

  /// No description provided for @oldPrice.
  ///
  /// In en, this message translates to:
  /// **'Old price'**
  String get oldPrice;

  /// No description provided for @newPrice.
  ///
  /// In en, this message translates to:
  /// **'New price'**
  String get newPrice;

  /// No description provided for @applyPrices.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Apply} =1{Apply 1 price} other{Apply {count} prices}}'**
  String applyPrices(int count);

  /// No description provided for @pricesApplied.
  ///
  /// In en, this message translates to:
  /// **'Prices updated'**
  String get pricesApplied;

  /// No description provided for @boughtInUsd.
  ///
  /// In en, this message translates to:
  /// **'Bought in dollars'**
  String get boughtInUsd;

  /// No description provided for @openRates.
  ///
  /// In en, this message translates to:
  /// **'Change the dollar rate'**
  String get openRates;

  /// No description provided for @navClose.
  ///
  /// In en, this message translates to:
  /// **'Expenses & close'**
  String get navClose;

  /// No description provided for @todaySales.
  ///
  /// In en, this message translates to:
  /// **'Sales today'**
  String get todaySales;

  /// No description provided for @salesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale} other{{count} sales}}'**
  String salesCount(int count);

  /// No description provided for @expectedCash.
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get expectedCash;

  /// No description provided for @needsDetails.
  ///
  /// In en, this message translates to:
  /// **'Needs details'**
  String get needsDetails;

  /// No description provided for @needsDetailsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 medicine needs details} other{{count} medicines need details}}'**
  String needsDetailsCount(int count);

  /// No description provided for @needsDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Added quickly. Fill the scientific name, strength and form.'**
  String get needsDetailsHint;

  /// No description provided for @noNeedsDetails.
  ///
  /// In en, this message translates to:
  /// **'Every medicine has its details'**
  String get noNeedsDetails;

  /// No description provided for @dayClosed.
  ///
  /// In en, this message translates to:
  /// **'Day closed'**
  String get dayClosed;

  /// No description provided for @dayOpen.
  ///
  /// In en, this message translates to:
  /// **'Day not closed yet'**
  String get dayOpen;

  /// No description provided for @customersOwe.
  ///
  /// In en, this message translates to:
  /// **'Customers owe'**
  String get customersOwe;

  /// No description provided for @owedToSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Owed to suppliers'**
  String get owedToSuppliers;

  /// No description provided for @tabSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get tabSuppliers;

  /// No description provided for @tabCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get tabCustomers;

  /// No description provided for @searchParties.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get searchParties;

  /// No description provided for @noSuppliers.
  ///
  /// In en, this message translates to:
  /// **'No suppliers yet'**
  String get noSuppliers;

  /// No description provided for @noCustomers.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get noCustomers;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @settled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get settled;

  /// No description provided for @inCredit.
  ///
  /// In en, this message translates to:
  /// **'In credit'**
  String get inCredit;

  /// No description provided for @lastPaymentOn.
  ///
  /// In en, this message translates to:
  /// **'Last payment {date}'**
  String lastPaymentOn(String date);

  /// No description provided for @noPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet'**
  String get noPayments;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editDetails;

  /// No description provided for @supplierKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get supplierKind;

  /// No description provided for @kindWholesaler.
  ///
  /// In en, this message translates to:
  /// **'Wholesaler'**
  String get kindWholesaler;

  /// No description provided for @kindCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get kindCompany;

  /// No description provided for @kindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get kindOther;

  /// No description provided for @creditLimit.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get creditLimit;

  /// No description provided for @creditLimitHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no limit'**
  String get creditLimitHint;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @paySupplier.
  ///
  /// In en, this message translates to:
  /// **'Pay supplier'**
  String get paySupplier;

  /// No description provided for @receivePayment.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get receivePayment;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @methodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get methodCash;

  /// No description provided for @methodTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get methodTransfer;

  /// No description provided for @paymentSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get paymentSaved;

  /// No description provided for @statement.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statement;

  /// No description provided for @noStatement.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get noStatement;

  /// No description provided for @stPurchase.
  ///
  /// In en, this message translates to:
  /// **'Invoice {ref}'**
  String stPurchase(String ref);

  /// No description provided for @stSaleOnAccount.
  ///
  /// In en, this message translates to:
  /// **'Sale {ref} on account'**
  String stSaleOnAccount(String ref);

  /// No description provided for @stReturned.
  ///
  /// In en, this message translates to:
  /// **'Return {ref}'**
  String stReturned(String ref);

  /// No description provided for @stPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get stPayment;

  /// No description provided for @stAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get stAdjust;

  /// No description provided for @sendReminder.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp reminder'**
  String get sendReminder;

  /// No description provided for @noPhone.
  ///
  /// In en, this message translates to:
  /// **'Add a phone number first'**
  String get noPhone;

  /// No description provided for @whatsappFailed.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp could not be opened'**
  String get whatsappFailed;

  /// No description provided for @overLimit.
  ///
  /// In en, this message translates to:
  /// **'Over credit limit'**
  String get overLimit;

  /// No description provided for @creditLimitConfirm.
  ///
  /// In en, this message translates to:
  /// **'{name} will owe {amount}, above the credit limit of {limit}. Sell on account anyway?'**
  String creditLimitConfirm(String name, String amount, String limit);

  /// No description provided for @problemAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero'**
  String get problemAmount;

  /// No description provided for @problemName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get problemName;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @noExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses today'**
  String get noExpenses;

  /// No description provided for @expRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get expRent;

  /// No description provided for @expSalary.
  ///
  /// In en, this message translates to:
  /// **'Salaries'**
  String get expSalary;

  /// No description provided for @expGenerator.
  ///
  /// In en, this message translates to:
  /// **'Generator'**
  String get expGenerator;

  /// No description provided for @expElectricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get expElectricity;

  /// No description provided for @expOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expOther;

  /// No description provided for @fromCash.
  ///
  /// In en, this message translates to:
  /// **'Paid from the drawer'**
  String get fromCash;

  /// No description provided for @salesCash.
  ///
  /// In en, this message translates to:
  /// **'Cash sales'**
  String get salesCash;

  /// No description provided for @salesAccount.
  ///
  /// In en, this message translates to:
  /// **'Sales on account'**
  String get salesAccount;

  /// No description provided for @salesCard.
  ///
  /// In en, this message translates to:
  /// **'Card sales'**
  String get salesCard;

  /// No description provided for @refundsLabel.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get refundsLabel;

  /// No description provided for @customerPayments.
  ///
  /// In en, this message translates to:
  /// **'Received from customers'**
  String get customerPayments;

  /// No description provided for @supplierPayments.
  ///
  /// In en, this message translates to:
  /// **'Paid to suppliers'**
  String get supplierPayments;

  /// No description provided for @netSales.
  ///
  /// In en, this message translates to:
  /// **'Net sales'**
  String get netSales;

  /// No description provided for @costOfGoods.
  ///
  /// In en, this message translates to:
  /// **'Cost of goods'**
  String get costOfGoods;

  /// No description provided for @grossProfit.
  ///
  /// In en, this message translates to:
  /// **'Gross profit'**
  String get grossProfit;

  /// No description provided for @netProfit.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get netProfit;

  /// No description provided for @countedCash.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get countedCash;

  /// No description provided for @difference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get difference;

  /// No description provided for @closeDay.
  ///
  /// In en, this message translates to:
  /// **'Close the day'**
  String get closeDay;

  /// No description provided for @closeDayConfirm.
  ///
  /// In en, this message translates to:
  /// **'Close {date} with {amount} counted? The totals are kept as they are now.'**
  String closeDayConfirm(String date, String amount);

  /// No description provided for @dayClosedAt.
  ///
  /// In en, this message translates to:
  /// **'Closed at {time}'**
  String dayClosedAt(String time);

  /// No description provided for @closeSaved.
  ///
  /// In en, this message translates to:
  /// **'Day closed'**
  String get closeSaved;

  /// No description provided for @recentCloses.
  ///
  /// In en, this message translates to:
  /// **'Recent closes'**
  String get recentCloses;

  /// No description provided for @cashOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get cashOver;

  /// No description provided for @cashShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get cashShort;

  /// No description provided for @dayTotals.
  ///
  /// In en, this message translates to:
  /// **'Totals'**
  String get dayTotals;

  /// No description provided for @cashDrawer.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer'**
  String get cashDrawer;

  /// No description provided for @usersRoles.
  ///
  /// In en, this message translates to:
  /// **'Users and roles'**
  String get usersRoles;

  /// No description provided for @rolesOffHint.
  ///
  /// In en, this message translates to:
  /// **'One user. Switch on to add clerks with their own PIN.'**
  String get rolesOffHint;

  /// No description provided for @enableRoles.
  ///
  /// In en, this message translates to:
  /// **'Switch on roles'**
  String get enableRoles;

  /// No description provided for @disableRoles.
  ///
  /// In en, this message translates to:
  /// **'Switch off roles'**
  String get disableRoles;

  /// No description provided for @disableRolesConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch off roles? Everyone will work as the owner without a PIN.'**
  String get disableRolesConfirm;

  /// No description provided for @ownerName.
  ///
  /// In en, this message translates to:
  /// **'Owner name'**
  String get ownerName;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pin;

  /// No description provided for @pinRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat PIN'**
  String get pinRepeat;

  /// No description provided for @pinHint.
  ///
  /// In en, this message translates to:
  /// **'4 to 8 digits'**
  String get pinHint;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs are not the same'**
  String get pinMismatch;

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get wrongPin;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleClerk.
  ///
  /// In en, this message translates to:
  /// **'Clerk'**
  String get roleClerk;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add user'**
  String get addUser;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Switch off'**
  String get deactivate;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activate;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get inactive;

  /// No description provided for @switchUser.
  ///
  /// In en, this message translates to:
  /// **'Switch user'**
  String get switchUser;

  /// No description provided for @whoIsWorking.
  ///
  /// In en, this message translates to:
  /// **'Who is working?'**
  String get whoIsWorking;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'PIN for {name}'**
  String enterPin(String name);

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @ownerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can do this'**
  String get ownerOnly;

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @quickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Fill the rest later from the Needs details list.'**
  String get quickAddHint;

  /// No description provided for @packPrice.
  ///
  /// In en, this message translates to:
  /// **'Pack price'**
  String get packPrice;

  /// No description provided for @packSize.
  ///
  /// In en, this message translates to:
  /// **'Units in pack'**
  String get packSize;

  /// No description provided for @packSizeHint.
  ///
  /// In en, this message translates to:
  /// **'1 means sold whole'**
  String get packSizeHint;

  /// No description provided for @medicineAdded.
  ///
  /// In en, this message translates to:
  /// **'Medicine added'**
  String get medicineAdded;

  /// No description provided for @unknownCode.
  ///
  /// In en, this message translates to:
  /// **'Barcode {code} is not in the list'**
  String unknownCode(String code);

  /// No description provided for @unknownCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Add it as a new medicine or link it to one you have. It will be found next time.'**
  String get unknownCodeHint;

  /// No description provided for @addNewMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add new medicine'**
  String get addNewMedicine;

  /// No description provided for @linkToExisting.
  ///
  /// In en, this message translates to:
  /// **'Link to existing'**
  String get linkToExisting;

  /// No description provided for @codeLinked.
  ///
  /// In en, this message translates to:
  /// **'Barcode linked to {name}'**
  String codeLinked(String name);

  /// No description provided for @codeInUse.
  ///
  /// In en, this message translates to:
  /// **'This barcode belongs to another medicine'**
  String get codeInUse;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan or type a barcode'**
  String get scanHint;

  /// No description provided for @scanFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled from the pack code'**
  String get scanFilled;

  /// No description provided for @packsOnHand.
  ///
  /// In en, this message translates to:
  /// **'Packs on hand'**
  String get packsOnHand;

  /// No description provided for @packsOnHandHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Lets you sell it straight away.'**
  String get packsOnHandHint;

  /// No description provided for @costPerPack.
  ///
  /// In en, this message translates to:
  /// **'Cost per pack'**
  String get costPerPack;

  /// No description provided for @costPerPackHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty if unknown; the pack price is used.'**
  String get costPerPackHint;

  /// No description provided for @problemExpiryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the expiry date of the packs on hand'**
  String get problemExpiryRequired;

  /// No description provided for @closeSavedBackup.
  ///
  /// In en, this message translates to:
  /// **'Day closed. Backup saved.'**
  String get closeSavedBackup;

  /// No description provided for @closeSavedBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Day closed, but the backup failed. Try Back up now in Settings.'**
  String get closeSavedBackupFailed;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backupTitle;

  /// No description provided for @backupNone.
  ///
  /// In en, this message translates to:
  /// **'No backup yet. One is saved each time you close the day.'**
  String get backupNone;

  /// No description provided for @backupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup failed'**
  String get backupFailed;

  /// No description provided for @backupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String backupLast(String when);

  /// No description provided for @backupKept.
  ///
  /// In en, this message translates to:
  /// **'The last {count} are kept on this device.'**
  String backupKept(String count);

  /// No description provided for @activationTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate Pharmacy Manager'**
  String get activationTitle;

  /// No description provided for @activationHint.
  ///
  /// In en, this message translates to:
  /// **'Send this device code to us by phone or WhatsApp. You will get an activation code back.'**
  String get activationHint;

  /// No description provided for @activationCode.
  ///
  /// In en, this message translates to:
  /// **'Activation code'**
  String get activationCode;

  /// No description provided for @activationCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Paste it as you received it; dashes and spaces do not matter.'**
  String get activationCodeHint;

  /// No description provided for @activationOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'This code was made for another device. Send us the device code shown above.'**
  String get activationOtherDevice;

  /// No description provided for @activationBadCode.
  ///
  /// In en, this message translates to:
  /// **'This code is not valid. Check that it was copied whole.'**
  String get activationBadCode;

  /// No description provided for @activationUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This does not look like an activation code.'**
  String get activationUnreadable;

  /// No description provided for @tryDemo.
  ///
  /// In en, this message translates to:
  /// **'Try the demo'**
  String get tryDemo;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String setupTitle(String name);

  /// No description provided for @setupChoose.
  ///
  /// In en, this message translates to:
  /// **'Is this a new pharmacy on this app, or are you moving from another device?'**
  String get setupChoose;

  /// No description provided for @setupNew.
  ///
  /// In en, this message translates to:
  /// **'Start a new pharmacy'**
  String get setupNew;

  /// No description provided for @setupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get setupRestore;

  /// No description provided for @setupOwnerTitle.
  ///
  /// In en, this message translates to:
  /// **'Owner PIN'**
  String get setupOwnerTitle;

  /// No description provided for @ownerPinHint.
  ///
  /// In en, this message translates to:
  /// **'This PIN opens the pharmacy\'s data each morning. Choose 6 to 8 digits that only you know.'**
  String get ownerPinHint;

  /// No description provided for @secureExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect your data'**
  String get secureExistingTitle;

  /// No description provided for @secureExistingHint.
  ///
  /// In en, this message translates to:
  /// **'Your data is kept. From now on it opens with a PIN.'**
  String get secureExistingHint;

  /// No description provided for @pharmacyName.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy name'**
  String get pharmacyName;

  /// No description provided for @pharmacyNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the pharmacy name'**
  String get pharmacyNameRequired;

  /// No description provided for @ownerPin.
  ///
  /// In en, this message translates to:
  /// **'Owner PIN'**
  String get ownerPin;

  /// No description provided for @newOwnerPin.
  ///
  /// In en, this message translates to:
  /// **'New owner PIN'**
  String get newOwnerPin;

  /// No description provided for @pinAgain.
  ///
  /// In en, this message translates to:
  /// **'PIN again'**
  String get pinAgain;

  /// No description provided for @ownerPinRule.
  ///
  /// In en, this message translates to:
  /// **'The PIN must be 6 to 8 digits'**
  String get ownerPinRule;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @backupPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPasswordTitle;

  /// No description provided for @backupPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Backups open with this password on any device. Use at least 8 characters, write it on paper and keep it away from the device.'**
  String get backupPasswordHint;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPassword;

  /// No description provided for @passwordAgain.
  ///
  /// In en, this message translates to:
  /// **'Password again'**
  String get passwordAgain;

  /// No description provided for @backupPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get backupPasswordRule;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords are not the same'**
  String get passwordMismatch;

  /// No description provided for @backupPasswordWrote.
  ///
  /// In en, this message translates to:
  /// **'I wrote the backup password on paper'**
  String get backupPasswordWrote;

  /// No description provided for @backupPasswordWriteDown.
  ///
  /// In en, this message translates to:
  /// **'Write the password down first, then tick the box'**
  String get backupPasswordWriteDown;

  /// No description provided for @masterKeyNotice.
  ///
  /// In en, this message translates to:
  /// **'Good to know: the app maker holds a recovery key that can open your data if you forget your PIN and password. It is used only for recovery and support, with your permission.'**
  String get masterKeyNotice;

  /// No description provided for @finishSetup.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finishSetup;

  /// No description provided for @working.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get working;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get restoreTitle;

  /// No description provided for @restoreHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file (.phbk), for example from a USB stick or a WhatsApp download.'**
  String get restoreHint;

  /// No description provided for @backupFile.
  ///
  /// In en, this message translates to:
  /// **'Backup file'**
  String get backupFile;

  /// No description provided for @chooseBackupFile.
  ///
  /// In en, this message translates to:
  /// **'Choose the backup file'**
  String get chooseBackupFile;

  /// No description provided for @chooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another file'**
  String get chooseAnother;

  /// No description provided for @backupMadeOn.
  ///
  /// In en, this message translates to:
  /// **'Backup made on {date} at {time}'**
  String backupMadeOn(String date, String time);

  /// No description provided for @useRecoveryKey.
  ///
  /// In en, this message translates to:
  /// **'I have a recovery key instead of the password'**
  String get useRecoveryKey;

  /// No description provided for @recoveryKey.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get recoveryKey;

  /// No description provided for @restoreNewPin.
  ///
  /// In en, this message translates to:
  /// **'Choose the owner PIN for this device.'**
  String get restoreNewPin;

  /// No description provided for @recoveryNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new backup password.'**
  String get recoveryNewPassword;

  /// No description provided for @restoreNow.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreNow;

  /// No description provided for @restoreDamaged.
  ///
  /// In en, this message translates to:
  /// **'This file is not a backup, or it is damaged.'**
  String get restoreDamaged;

  /// No description provided for @restoreNewerApp.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of the app. Update the app first.'**
  String get restoreNewerApp;

  /// No description provided for @restoreNeedsRecovery.
  ///
  /// In en, this message translates to:
  /// **'This backup has no password. Use a recovery key.'**
  String get restoreNeedsRecovery;

  /// No description provided for @backupPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong backup password'**
  String get backupPasswordWrong;

  /// No description provided for @recoveryKeyWrong.
  ///
  /// In en, this message translates to:
  /// **'This recovery key does not open the data'**
  String get recoveryKeyWrong;

  /// No description provided for @unlockHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the owner PIN to open the pharmacy\'s data.'**
  String get unlockHint;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get unlock;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get pinWrong;

  /// No description provided for @pinWaitBeforeRetry.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Wait 30 seconds.'**
  String get pinWaitBeforeRetry;

  /// No description provided for @forgotPin.
  ///
  /// In en, this message translates to:
  /// **'Forgot the PIN?'**
  String get forgotPin;

  /// No description provided for @recoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Send this recovery request to the app maker by WhatsApp. You will get a recovery key back. Your data then gets a new key and a new PIN.'**
  String get recoveryHint;

  /// No description provided for @recoverData.
  ///
  /// In en, this message translates to:
  /// **'Recover'**
  String get recoverData;

  /// No description provided for @securityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securityTitle;

  /// No description provided for @changeOwnerPin.
  ///
  /// In en, this message translates to:
  /// **'Change owner PIN'**
  String get changeOwnerPin;

  /// No description provided for @changeBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Change backup password'**
  String get changeBackupPassword;

  /// No description provided for @currentPin.
  ///
  /// In en, this message translates to:
  /// **'Current PIN'**
  String get currentPin;

  /// No description provided for @secretChanged.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get secretChanged;

  /// No description provided for @lockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get lockNow;

  /// No description provided for @restoreFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get restoreFromBackup;

  /// No description provided for @restoreReplaceWarning.
  ///
  /// In en, this message translates to:
  /// **'Restoring replaces all data on this device with the backup. The current data is kept aside until the next restore.'**
  String get restoreReplaceWarning;

  /// No description provided for @saveBackupCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get saveBackupCopy;

  /// No description provided for @backupCopySaved.
  ///
  /// In en, this message translates to:
  /// **'Copy saved'**
  String get backupCopySaved;

  /// No description provided for @backupReminder.
  ///
  /// In en, this message translates to:
  /// **'No backup copy has left this device for over a week. Save one to a USB stick or send it to yourself.'**
  String get backupReminder;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo: made-up data. Nothing here is saved to a real pharmacy.'**
  String get demoBanner;

  /// No description provided for @exitDemo.
  ///
  /// In en, this message translates to:
  /// **'Leave the demo'**
  String get exitDemo;

  /// No description provided for @logo.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get logo;

  /// No description provided for @chooseLogo.
  ///
  /// In en, this message translates to:
  /// **'Choose a logo'**
  String get chooseLogo;

  /// No description provided for @westernDigits.
  ///
  /// In en, this message translates to:
  /// **'Western digits (123)'**
  String get westernDigits;

  /// No description provided for @removeLogo.
  ///
  /// In en, this message translates to:
  /// **'Remove the logo'**
  String get removeLogo;

  /// No description provided for @logoUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This picture could not be read. Use a PNG or JPG file.'**
  String get logoUnreadable;

  /// No description provided for @recoverySheet.
  ///
  /// In en, this message translates to:
  /// **'Recovery sheet'**
  String get recoverySheet;

  /// No description provided for @recoverySheetHint.
  ///
  /// In en, this message translates to:
  /// **'Save the recovery sheet, print it, and write the password on it by hand. The file itself does not contain the password.'**
  String get recoverySheetHint;

  /// No description provided for @recoverySheetSave.
  ///
  /// In en, this message translates to:
  /// **'Save the recovery sheet'**
  String get recoverySheetSave;

  /// No description provided for @recoverySheetDevice.
  ///
  /// In en, this message translates to:
  /// **'Device code:'**
  String get recoverySheetDevice;

  /// No description provided for @recoverySheetKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep this page in a safe place away from the device. Anyone with the password and a backup file can open the pharmacy\'s data.'**
  String get recoverySheetKeep;

  /// No description provided for @recoverySheetHow.
  ///
  /// In en, this message translates to:
  /// **'If the device breaks or is lost'**
  String get recoverySheetHow;

  /// No description provided for @recoverySheetStep1.
  ///
  /// In en, this message translates to:
  /// **'Install the app on the new device and send us its device code to get a new activation code.'**
  String get recoverySheetStep1;

  /// No description provided for @recoverySheetStep2.
  ///
  /// In en, this message translates to:
  /// **'Choose \"Restore from a backup\" and pick the newest .phbk file.'**
  String get recoverySheetStep2;

  /// No description provided for @recoverySheetStep3.
  ///
  /// In en, this message translates to:
  /// **'Enter the backup password from this page.'**
  String get recoverySheetStep3;

  /// No description provided for @recoverySheetLost.
  ///
  /// In en, this message translates to:
  /// **'Lost the password? Contact the app maker, who can send a recovery key.'**
  String get recoverySheetLost;

  /// No description provided for @setupPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get setupPrinterTitle;

  /// No description provided for @setupPrinterHint.
  ///
  /// In en, this message translates to:
  /// **'Everything is saved. Try the printer now, or set it up later in Settings.'**
  String get setupPrinterHint;

  /// No description provided for @openApp.
  ///
  /// In en, this message translates to:
  /// **'Open the app'**
  String get openApp;

  /// No description provided for @medicineLibrary.
  ///
  /// In en, this message translates to:
  /// **'Medicine library'**
  String get medicineLibrary;

  /// No description provided for @noLibrary.
  ///
  /// In en, this message translates to:
  /// **'No medicine library yet'**
  String get noLibrary;

  /// No description provided for @noLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Load the library file you received, for example from a USB stick. Then new medicines come with their details filled in.'**
  String get noLibraryHint;

  /// No description provided for @libraryVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · {count} medicines'**
  String libraryVersion(String version, String count);

  /// No description provided for @libraryLoadFile.
  ///
  /// In en, this message translates to:
  /// **'Load from file'**
  String get libraryLoadFile;

  /// No description provided for @libraryCheckOnline.
  ///
  /// In en, this message translates to:
  /// **'Check the internet'**
  String get libraryCheckOnline;

  /// No description provided for @librarySupportEnded.
  ///
  /// In en, this message translates to:
  /// **'Support has ended, so internet updates are off. Everything else keeps working.'**
  String get librarySupportEnded;

  /// No description provided for @libraryUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You have the latest library'**
  String get libraryUpToDate;

  /// No description provided for @libraryLoaded.
  ///
  /// In en, this message translates to:
  /// **'Library loaded. Medicines updated: {updated}. To review: {differences}.'**
  String libraryLoaded(String updated, String differences);

  /// No description provided for @libraryUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This is not a library file, or it is damaged.'**
  String get libraryUnreadable;

  /// No description provided for @libraryBadSignature.
  ///
  /// In en, this message translates to:
  /// **'This file did not come from us, or it was changed. It was not loaded.'**
  String get libraryBadSignature;

  /// No description provided for @libraryNewerFormat.
  ///
  /// In en, this message translates to:
  /// **'This library needs a newer version of the app.'**
  String get libraryNewerFormat;

  /// No description provided for @libraryOlder.
  ///
  /// In en, this message translates to:
  /// **'This library is older than the one you have.'**
  String get libraryOlder;

  /// No description provided for @libraryOffline.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Try again when online, or load a file.'**
  String get libraryOffline;

  /// No description provided for @differencesTitle.
  ///
  /// In en, this message translates to:
  /// **'To review ({count})'**
  String differencesTitle(String count);

  /// No description provided for @differencesHint.
  ///
  /// In en, this message translates to:
  /// **'You edited these values and the library changed them too. Yours stay until you choose.'**
  String get differencesHint;

  /// No description provided for @mineValue.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get mineValue;

  /// No description provided for @libraryValue.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryValue;

  /// No description provided for @keepMine.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get keepMine;

  /// No description provided for @takeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Take the library\'s'**
  String get takeLibrary;

  /// No description provided for @keepAllMine.
  ///
  /// In en, this message translates to:
  /// **'Keep all mine'**
  String get keepAllMine;

  /// No description provided for @takeAllLibrary.
  ///
  /// In en, this message translates to:
  /// **'Take all from the library'**
  String get takeAllLibrary;

  /// No description provided for @resolveAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'This settles all {count} differences at once.'**
  String resolveAllConfirm(String count);

  /// No description provided for @officialPriceUnit.
  ///
  /// In en, this message translates to:
  /// **'Official price (one unit)'**
  String get officialPriceUnit;

  /// No description provided for @addFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Add from the library'**
  String get addFromLibrary;

  /// No description provided for @librarySearch.
  ///
  /// In en, this message translates to:
  /// **'Name, scientific name or barcode'**
  String get librarySearch;

  /// No description provided for @notInLibraryQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Not here: quick add'**
  String get notInLibraryQuickAdd;

  /// No description provided for @alreadyInStockList.
  ///
  /// In en, this message translates to:
  /// **'This medicine is already in your stock list'**
  String get alreadyInStockList;

  /// No description provided for @packPriceRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the pack price'**
  String get packPriceRequired;

  /// No description provided for @minPacksInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the minimum as a whole number of packs'**
  String get minPacksInvalid;

  /// No description provided for @minPacks.
  ///
  /// In en, this message translates to:
  /// **'Minimum stock, in packs (optional)'**
  String get minPacks;

  /// No description provided for @referencePrice.
  ///
  /// In en, this message translates to:
  /// **'Reference price: {price}'**
  String referencePrice(String price);

  /// No description provided for @instructionLabel.
  ///
  /// In en, this message translates to:
  /// **'Instruction label'**
  String get instructionLabel;

  /// No description provided for @quickTemplates.
  ///
  /// In en, this message translates to:
  /// **'Quick templates'**
  String get quickTemplates;

  /// No description provided for @onceDaily.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get onceDaily;

  /// No description provided for @twiceDailyAfterFood.
  ///
  /// In en, this message translates to:
  /// **'Twice a day after food'**
  String get twiceDailyAfterFood;

  /// No description provided for @threeTimesDaily.
  ///
  /// In en, this message translates to:
  /// **'Three times a day'**
  String get threeTimesDaily;

  /// No description provided for @patientOptional.
  ///
  /// In en, this message translates to:
  /// **'Patient name (optional)'**
  String get patientOptional;

  /// No description provided for @dose.
  ///
  /// In en, this message translates to:
  /// **'Dose'**
  String get dose;

  /// No description provided for @doseHint.
  ///
  /// In en, this message translates to:
  /// **'As the pharmacist writes it'**
  String get doseHint;

  /// No description provided for @timeMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get timeMorning;

  /// No description provided for @timeNoon.
  ///
  /// In en, this message translates to:
  /// **'Noon'**
  String get timeNoon;

  /// No description provided for @timeEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get timeEvening;

  /// No description provided for @timeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get timeNight;

  /// No description provided for @foodAny.
  ///
  /// In en, this message translates to:
  /// **'Food: not stated'**
  String get foodAny;

  /// No description provided for @foodBefore.
  ///
  /// In en, this message translates to:
  /// **'Before food'**
  String get foodBefore;

  /// No description provided for @foodWith.
  ///
  /// In en, this message translates to:
  /// **'With food'**
  String get foodWith;

  /// No description provided for @foodAfter.
  ///
  /// In en, this message translates to:
  /// **'After food'**
  String get foodAfter;

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'Number of days (optional)'**
  String get durationDays;

  /// No description provided for @forDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{For 1 day} other{For {n} days}}'**
  String forDays(int n);

  /// No description provided for @labelEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write a dose, a time or a note first'**
  String get labelEmpty;

  /// No description provided for @saveAsMedicineDefault.
  ///
  /// In en, this message translates to:
  /// **'Save for this medicine'**
  String get saveAsMedicineDefault;

  /// No description provided for @saveAsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get saveAsTemplate;

  /// No description provided for @templateName.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get templateName;

  /// No description provided for @deleteTemplateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the template \"{title}\"?'**
  String deleteTemplateConfirm(String title);

  /// No description provided for @labelForWhich.
  ///
  /// In en, this message translates to:
  /// **'Label for which medicine?'**
  String get labelForWhich;

  /// No description provided for @demoPrintMark.
  ///
  /// In en, this message translates to:
  /// **'DEMO · not a real receipt'**
  String get demoPrintMark;

  /// No description provided for @supportFile.
  ///
  /// In en, this message translates to:
  /// **'Support file'**
  String get supportFile;

  /// No description provided for @supportFileHint.
  ///
  /// In en, this message translates to:
  /// **'This is everything in the file. It has versions and errors, but no customers, prices or sales. Send it only to the app maker.'**
  String get supportFileHint;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @notInLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'No longer in the library ({count})'**
  String notInLibraryTitle(String count);

  /// No description provided for @notInLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'They stay in your stock list as they are.'**
  String get notInLibraryHint;

  /// No description provided for @printerHelpWindows.
  ///
  /// In en, this message translates to:
  /// **'USB and Bluetooth: install or pair the printer in Windows first, then choose it here. This choice stays on this computer.'**
  String get printerHelpWindows;

  /// No description provided for @printerInstalled.
  ///
  /// In en, this message translates to:
  /// **'USB, Bluetooth or shared'**
  String get printerInstalled;

  /// No description provided for @printerNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network (Wi-Fi or cable)'**
  String get printerNetwork;

  /// No description provided for @printerChoose.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer in Windows'**
  String get printerChoose;

  /// No description provided for @printerRefresh.
  ///
  /// In en, this message translates to:
  /// **'Look again'**
  String get printerRefresh;

  /// No description provided for @printerNoneInstalled.
  ///
  /// In en, this message translates to:
  /// **'Windows has no printers installed'**
  String get printerNoneInstalled;

  /// No description provided for @printerOffline.
  ///
  /// In en, this message translates to:
  /// **'The printer is off or not connected. Check it, then print again.'**
  String get printerOffline;

  /// No description provided for @printerPaper.
  ///
  /// In en, this message translates to:
  /// **'Check the printer\'s paper and cover, then print again.'**
  String get printerPaper;

  /// No description provided for @printerGone.
  ///
  /// In en, this message translates to:
  /// **'Windows no longer has this printer. Choose it again in Settings.'**
  String get printerGone;

  /// No description provided for @printerRefused.
  ///
  /// In en, this message translates to:
  /// **'Windows could not send this to the printer. Print again, or restart the printer.'**
  String get printerRefused;

  /// No description provided for @scanWithCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan with the camera'**
  String get scanWithCamera;

  /// No description provided for @scanLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get scanLight;

  /// No description provided for @scanAimPack.
  ///
  /// In en, this message translates to:
  /// **'Hold the barcode on the pack inside the frame'**
  String get scanAimPack;

  /// No description provided for @scanAimQr.
  ///
  /// In en, this message translates to:
  /// **'Hold the activation QR code inside the frame'**
  String get scanAimQr;

  /// No description provided for @cameraDenied.
  ///
  /// In en, this message translates to:
  /// **'The camera is not allowed for this app. Allow it in the device\'s settings, then try again.'**
  String get cameraDenied;

  /// No description provided for @cameraInUse.
  ///
  /// In en, this message translates to:
  /// **'Another app is using the camera. Close it, then try again.'**
  String get cameraInUse;

  /// No description provided for @cameraMissing.
  ///
  /// In en, this message translates to:
  /// **'No camera was found on this device. Type the code instead.'**
  String get cameraMissing;

  /// No description provided for @cameraFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera stopped working. Try again, or type the code instead.'**
  String get cameraFailed;

  /// No description provided for @scanRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get scanRetry;

  /// No description provided for @navSalesShort.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get navSalesShort;

  /// No description provided for @navStockShort.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get navStockShort;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @cartNone.
  ///
  /// In en, this message translates to:
  /// **'The cart is empty'**
  String get cartNone;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @cartCleared.
  ///
  /// In en, this message translates to:
  /// **'Cart cleared'**
  String get cartCleared;

  /// No description provided for @quickAddChoice.
  ///
  /// In en, this message translates to:
  /// **'Name, price and pack size. Complete the rest later.'**
  String get quickAddChoice;

  /// No description provided for @addMedicineChoice.
  ///
  /// In en, this message translates to:
  /// **'All details: units, barcode, minimum stock.'**
  String get addMedicineChoice;

  /// No description provided for @needsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get needsAttention;

  /// No description provided for @allGood.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs attention right now'**
  String get allGood;

  /// No description provided for @startSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get startSale;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get chooseDate;

  /// No description provided for @dateTime.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateTime;

  /// No description provided for @lineRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String lineRemoved(String name);

  /// No description provided for @attentionReorder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 medicine is low or out of stock} other{{count} medicines are low or out of stock}}'**
  String attentionReorder(int count);

  /// No description provided for @attentionExpiring.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 batch expires within 30 days} other{{count} batches expire within 30 days}}'**
  String attentionExpiring(int count);

  /// No description provided for @attentionExpired.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expired batch is still in stock} other{{count} expired batches are still in stock}}'**
  String attentionExpired(int count);

  /// No description provided for @saleStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get saleStatus;

  /// No description provided for @mostSold.
  ///
  /// In en, this message translates to:
  /// **'Most sold'**
  String get mostSold;

  /// No description provided for @commonItems.
  ///
  /// In en, this message translates to:
  /// **'Common items'**
  String get commonItems;

  /// No description provided for @cashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// No description provided for @changeDue.
  ///
  /// In en, this message translates to:
  /// **'Change to return'**
  String get changeDue;

  /// No description provided for @cashMissing.
  ///
  /// In en, this message translates to:
  /// **'Still missing'**
  String get cashMissing;

  /// No description provided for @newOrder.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get newOrder;

  /// No description provided for @orderTemplates.
  ///
  /// In en, this message translates to:
  /// **'Order templates'**
  String get orderTemplates;

  /// No description provided for @orderTemplatesHint.
  ///
  /// In en, this message translates to:
  /// **'Save an order you write often and open it again whenever you need it.'**
  String get orderTemplatesHint;

  /// No description provided for @addTemplate.
  ///
  /// In en, this message translates to:
  /// **'Add template'**
  String get addTemplate;

  /// No description provided for @customizeOrder.
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get customizeOrder;

  /// No description provided for @runningLow.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get runningLow;

  /// No description provided for @addItems.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get addItems;

  /// No description provided for @itemsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search, or type anything'**
  String get itemsSearchHint;

  /// No description provided for @orderNoLines.
  ///
  /// In en, this message translates to:
  /// **'No items in this order yet'**
  String get orderNoLines;

  /// No description provided for @orderEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tick medicines from the list, or type anything that is not on it.'**
  String get orderEmptyHint;

  /// No description provided for @saveTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get saveTemplateAction;

  /// No description provided for @templateNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Give the template a name'**
  String get templateNameNeeded;

  /// No description provided for @orderTemplateSaved.
  ///
  /// In en, this message translates to:
  /// **'Template saved'**
  String get orderTemplateSaved;

  /// No description provided for @leaveOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving? The changes to this order will be lost.'**
  String get leaveOrderConfirm;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @addTyped.
  ///
  /// In en, this message translates to:
  /// **'Add \"{text}\" as written'**
  String addTyped(String text);

  /// No description provided for @addSelected.
  ///
  /// In en, this message translates to:
  /// **'Add ({count})'**
  String addSelected(int count);

  /// No description provided for @lowInTemplate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 running low} other{{count} running low}}'**
  String lowInTemplate(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
