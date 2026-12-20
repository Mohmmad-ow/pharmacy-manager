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
  /// **'Network printers (Wi-Fi or cable) work now. Bluetooth and USB printers come next.'**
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
