// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مدير الصيدلية';

  @override
  String get navToday => 'اليوم';

  @override
  String get navSell => 'نقطة البيع';

  @override
  String get navStock => 'الأدوية والمخزون';

  @override
  String get navAccounts => 'الحسابات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get foundationTitle => 'الأساس جاهز';

  @override
  String get foundationBody =>
      'قاعدة البيانات المشفّرة وسجل الحركات وسجل العمليات جاهزة. الشاشات تأتي في المراحل القادمة.';

  @override
  String get databaseEncrypted => 'قاعدة البيانات مشفّرة';

  @override
  String get language => 'اللغة';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get largeText => 'خط كبير';

  @override
  String get navReceive => 'استلام بضاعة';

  @override
  String get navExpiry => 'قائمة الانتهاء';

  @override
  String get navReorder => 'قائمة الطلب';

  @override
  String get comingLater => 'هذه الشاشة تأتي في مرحلة لاحقة.';

  @override
  String get pharmacyNameDefault => 'صيدليتي';

  @override
  String errorGeneric(String error) {
    return 'حدث خطأ: $error';
  }

  @override
  String get startupFailed => 'تعذّر فتح قاعدة البيانات';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get required => 'مطلوب';

  @override
  String get invalidNumber => 'أدخل رقماً';

  @override
  String get share => 'مشاركة';

  @override
  String get copy => 'نسخ';

  @override
  String get copied => 'تم النسخ';

  @override
  String get close => 'إغلاق';

  @override
  String get searchHint => 'ابحث…';

  @override
  String get unitBox => 'علبة';

  @override
  String get unitStrip => 'شريط';

  @override
  String get unitUnit => 'وحدة';

  @override
  String stockBoxesPlus(String boxes, String unit, String rest, String base) {
    return '$boxes $unit و$rest $base';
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
      other: 'باقي $count يوم',
      many: 'باقي $count يوماً',
      few: 'باقي $count أيام',
      two: 'باقي يومان',
      one: 'باقي يوم',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'انتهى منذ $count يوم',
      many: 'انتهى منذ $count يوماً',
      few: 'انتهى منذ $count أيام',
      two: 'انتهى منذ يومين',
      one: 'انتهى منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String get searchMedicines => 'ابحث بالاسم أو الاسم العلمي أو الباركود';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterLow => 'منخفض';

  @override
  String get filterOut => 'نفد';

  @override
  String get filterExpiring => 'ينتهي خلال 90 يوماً';

  @override
  String get allCategories => 'كل الفئات';

  @override
  String get addMedicine => 'إضافة دواء';

  @override
  String get editMedicine => 'تعديل الدواء';

  @override
  String get noMedicines => 'لا توجد أدوية بعد';

  @override
  String get noMedicinesHint =>
      'أضف دواءً ثم استلم فاتورة مذخر لإضافة المخزون.';

  @override
  String get noResults => 'لا نتائج مطابقة';

  @override
  String get outOfStock => 'نفد';

  @override
  String get lowStock => 'منخفض';

  @override
  String medicinesCount(int count) {
    return '$count دواء';
  }

  @override
  String get sectionNames => 'الأسماء';

  @override
  String get sectionStockPrice => 'المخزون والسعر';

  @override
  String get sectionFlags => 'خصائص';

  @override
  String get tradeNameAr => 'الاسم التجاري (عربي)';

  @override
  String get tradeNameEn => 'الاسم التجاري (إنجليزي)';

  @override
  String get scientificName => 'الاسم العلمي';

  @override
  String get strength => 'التركيز';

  @override
  String get dosageForm => 'الشكل الصيدلاني';

  @override
  String get category => 'الفئة';

  @override
  String get barcode => 'الباركود';

  @override
  String get baseUnit => 'الوحدة الأساسية (مثلاً قرص، مل)';

  @override
  String get minStock => 'الحد الأدنى بالوحدة الأساسية';

  @override
  String get sellingPrice => 'سعر البيع للوحدة الأساسية (د.ع)';

  @override
  String get officialPrice => 'السعر الرسمي للوحدة الأساسية (اختياري)';

  @override
  String get prescriptionOnly => 'بوصفة طبية فقط';

  @override
  String get chronic => 'دواء مزمن';

  @override
  String get keepCold => 'يحفظ في البراد';

  @override
  String get saleUnits => 'وحدات البيع';

  @override
  String get addUnit => 'إضافة وحدة';

  @override
  String get basePerUnit => 'عدد الوحدات الأساسية فيها';

  @override
  String get unitPrice => 'السعر (اختياري)';

  @override
  String get defaultSale => 'الافتراضية عند البيع';

  @override
  String deleteMedicineConfirm(String name) {
    return 'حذف $name؟ يبقى سجله محفوظاً.';
  }

  @override
  String get problemNameRequired => 'أدخل الاسم التجاري بالعربية أو الإنجليزية';

  @override
  String get problemScientificRequired => 'أدخل الاسم العلمي';

  @override
  String get problemBaseUnitRequired => 'أدخل الوحدة الأساسية';

  @override
  String get problemPriceNegative => 'لا يمكن أن يكون السعر سالباً';

  @override
  String get problemMinStockNegative => 'لا يمكن أن يكون الحد الأدنى سالباً';

  @override
  String get problemUnitRequired => 'أضف وحدة بيع واحدة على الأقل';

  @override
  String get problemUnitSize =>
      'يجب أن تحتوي كل وحدة على وحدة أساسية واحدة على الأقل';

  @override
  String get problemUnitDuplicate => 'لا تكرر نوع الوحدة';

  @override
  String get problemUnitDefault => 'اختر وحدة افتراضية واحدة فقط';

  @override
  String get tabOverview => 'نظرة عامة';

  @override
  String get tabBatches => 'الدفعات';

  @override
  String get tabUnits => 'الوحدات';

  @override
  String get inStock => 'المتوفر';

  @override
  String get nearestExpiry => 'أقرب انتهاء';

  @override
  String get price => 'السعر';

  @override
  String pricePerBase(String price, String base) {
    return '$price لكل $base';
  }

  @override
  String get batchNo => 'رقم الدفعة';

  @override
  String get expiry => 'الانتهاء';

  @override
  String get supplier => 'المذخر';

  @override
  String get costPerBase => 'الكلفة للوحدة الأساسية';

  @override
  String get quantity => 'الكمية';

  @override
  String get noBatches => 'لا توجد دفعات بعد. استلم فاتورة لإضافة مخزون.';

  @override
  String get showFinished => 'عرض الدفعات المنتهية';

  @override
  String get addSupplier => 'مذخر جديد';

  @override
  String get supplierName => 'اسم المذخر';

  @override
  String get phone => 'الهاتف';

  @override
  String get invoiceNo => 'رقم الفاتورة';

  @override
  String get invoiceDate => 'تاريخ الفاتورة';

  @override
  String get currency => 'العملة';

  @override
  String get currencyIqd => 'دينار';

  @override
  String get currencyUsd => 'دولار';

  @override
  String get exchangeRate => 'سعر الدولار بالدينار';

  @override
  String get items => 'المواد';

  @override
  String get addLine => 'إضافة مادة';

  @override
  String get medicine => 'الدواء';

  @override
  String get unit => 'الوحدة';

  @override
  String get qty => 'الكمية';

  @override
  String get bonus => 'بونص';

  @override
  String get unitCostIqd => 'كلفة الوحدة (د.ع)';

  @override
  String get unitCostUsd => 'كلفة الوحدة (\$)';

  @override
  String realCost(String cost, String base) {
    return 'الكلفة الفعلية $cost لكل $base';
  }

  @override
  String get invoiceTotal => 'مجموع الفاتورة';

  @override
  String baseReceived(String qty) {
    return 'المستلم $qty';
  }

  @override
  String get saveInvoice => 'حفظ الفاتورة';

  @override
  String get invoiceSaved => 'تم حفظ الفاتورة وتحديث المخزون.';

  @override
  String get pickMedicine => 'اختر دواءً';

  @override
  String get removeLine => 'حذف المادة';

  @override
  String get problemSupplier => 'اختر المذخر';

  @override
  String get problemInvoiceNo => 'أدخل رقم الفاتورة';

  @override
  String get problemRate => 'أدخل سعر الدولار';

  @override
  String get problemNoLines => 'أضف مادة واحدة على الأقل';

  @override
  String get problemQty => 'يجب أن تكون الكمية أكبر من صفر';

  @override
  String get problemBonus => 'لا يمكن أن يكون البونص سالباً';

  @override
  String get problemCost => 'لا يمكن أن تكون الكلفة سالبة';

  @override
  String get problemBatch => 'أدخل رقم الدفعة';

  @override
  String get problemExpired => 'يجب أن يكون الانتهاء بعد اليوم';

  @override
  String get problemMedicine => 'اختر دواءً لكل مادة';

  @override
  String get tab30 => '30 يوماً';

  @override
  String get tab60 => '60 يوماً';

  @override
  String get tab90 => '90 يوماً';

  @override
  String get tabExpired => 'منتهي';

  @override
  String get costAtRisk => 'الكلفة المعرضة للخسارة';

  @override
  String get batchesCount => 'الدفعات';

  @override
  String get writeOff => 'إتلاف';

  @override
  String writeOffConfirm(String qty, String name, String batch) {
    return 'إتلاف $qty من $name (دفعة $batch)؟ يُسجَّل ذلك في سجل العمليات.';
  }

  @override
  String get writtenOff => 'تم الإتلاف';

  @override
  String get noExpiring => 'لا شيء ينتهي خلال هذه الفترة';

  @override
  String expiryShareTitle(String period) {
    return 'قائمة الانتهاء · $period';
  }

  @override
  String get noReorder => 'كل المواد فوق الحد الأدنى';

  @override
  String get noSupplier => 'بدون مذخر';

  @override
  String stockOfMin(String stock, String min) {
    return '$stock من الحد الأدنى $min';
  }

  @override
  String get orderQty => 'الطلب';

  @override
  String get sendOrder => 'إرسال الطلبية';

  @override
  String get orderMessage => 'نص الطلبية';

  @override
  String get navSales => 'المبيعات والمرتجعات';

  @override
  String get sellSearchHint => 'ابحث أو امسح الباركود';

  @override
  String get cart => 'السلة';

  @override
  String get cartEmpty => 'ابحث عن دواء أو امسح الباركود لبدء البيع';

  @override
  String barcodeNotFound(String code) {
    return 'لا يوجد دواء بالباركود $code';
  }

  @override
  String get alternatives => 'البدائل';

  @override
  String get noAlternatives => 'لا يوجد بديل متوفر';

  @override
  String get showAlternatives => 'عرض البدائل';

  @override
  String get swapLine => 'استبدال ببديل';

  @override
  String get batchAuto => 'الأقرب انتهاءً';

  @override
  String get subtotal => 'المجموع';

  @override
  String get discount => 'الخصم';

  @override
  String get total => 'الإجمالي';

  @override
  String get payment => 'الدفع';

  @override
  String get payCash => 'نقداً';

  @override
  String get payAccount => 'بالآجل';

  @override
  String get payCard => 'بطاقة';

  @override
  String get customer => 'الزبون';

  @override
  String get chooseCustomer => 'اختر الزبون';

  @override
  String get addCustomer => 'زبون جديد';

  @override
  String get customerName => 'اسم الزبون';

  @override
  String get completeSale => 'إتمام البيع';

  @override
  String get clearCart => 'تفريغ';

  @override
  String saleSaved(String receipt) {
    return 'تم حفظ البيع $receipt';
  }

  @override
  String aboveOfficial(String price) {
    return 'أعلى من السعر الرسمي ($price)';
  }

  @override
  String get aboveOfficialConfirm =>
      'بعض المواد بسعر أعلى من السعر الرسمي. هل تريد البيع على أي حال؟';

  @override
  String get sellAnyway => 'البيع على أي حال';

  @override
  String notEnoughStock(String name, String available) {
    return 'الكمية غير كافية من $name: المتوفر $available';
  }

  @override
  String availableQty(String qty) {
    return 'المتوفر $qty';
  }

  @override
  String get problemDiscount => 'يجب أن يكون الخصم بين صفر والمجموع';

  @override
  String get problemCustomer => 'اختر الزبون للبيع بالآجل';

  @override
  String get saleUnitPrice => 'سعر الوحدة';

  @override
  String get receipt => 'الوصل';

  @override
  String get receiptNo => 'رقم الوصل';

  @override
  String get print => 'طباعة';

  @override
  String get reprint => 'إعادة الطباعة';

  @override
  String get printed => 'أُرسل إلى الطابعة';

  @override
  String printFailed(String error) {
    return 'تعذّرت الطباعة: $error';
  }

  @override
  String get printerNotSet => 'لم تُضف طابعة بعد. أضفها من الإعدادات.';

  @override
  String get clerk => 'البائع';

  @override
  String get owner => 'المالك';

  @override
  String get balanceOwed => 'الرصيد المستحق';

  @override
  String get receiptThanks => 'شكراً لكم، مع تمنياتنا بالشفاء العاجل';

  @override
  String get newSale => 'بيع جديد';

  @override
  String get salesEmpty => 'لا توجد مبيعات بعد';

  @override
  String get searchReceipt => 'ابحث برقم الوصل';

  @override
  String get statusCompleted => 'مكتمل';

  @override
  String get statusReturned => 'مُرجَع';

  @override
  String get statusVoided => 'ملغى';

  @override
  String get returnItems => 'إرجاع مواد';

  @override
  String returnedOf(String returned, String qty) {
    return 'أُرجع $returned من $qty';
  }

  @override
  String get refundTo => 'الاسترداد إلى';

  @override
  String get refundAccount => 'حساب الزبون';

  @override
  String get refundAmount => 'المبلغ المسترد';

  @override
  String get confirmReturn => 'تأكيد الإرجاع';

  @override
  String returnSaved(String amount) {
    return 'تم الإرجاع. المبلغ المسترد $amount';
  }

  @override
  String get nothingToReturn => 'اختر ما تريد إرجاعه';

  @override
  String get returnNote => 'ملاحظة (اختياري)';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مادة',
      many: '$count مادة',
      few: '$count مواد',
      two: 'مادتان',
      one: 'مادة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get printerSettings => 'طابعة الوصولات';

  @override
  String get printerHost => 'عنوان IP للطابعة';

  @override
  String get printerPort => 'المنفذ';

  @override
  String get paperWidth => 'عرض الورق';

  @override
  String get paper58 => '58 ملم';

  @override
  String get paper80 => '80 ملم';

  @override
  String get testPrint => 'طباعة صفحة تجريبية';

  @override
  String get testPageTitle => 'صفحة تجريبية';

  @override
  String get printerHelp =>
      'طابعات الشبكة (واي فاي أو سلك) تعمل الآن، وطابعات البلوتوث لاحقاً. هذا الاختيار يبقى على هذا الجهاز.';

  @override
  String get ratesTitle => 'سعر الدولار والأسعار';

  @override
  String get ratesHelp =>
      'عندما يتغير سعر الدولار تتغير أسعار المواد المستوردة. راجع الأسعار المقترحة وألغِ تحديد ما تريد إبقاءه ثم طبّق.';

  @override
  String get oldRate => 'السعر الذي حُدّدت عليه الأسعار';

  @override
  String get newRate => 'السعر الجديد';

  @override
  String get suggestPrices => 'اقتراح الأسعار';

  @override
  String get onlyUsd => 'فقط المواد المشتراة بالدولار';

  @override
  String get oldPrice => 'السعر القديم';

  @override
  String get newPrice => 'السعر الجديد';

  @override
  String applyPrices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تطبيق $count سعر',
      many: 'تطبيق $count سعراً',
      few: 'تطبيق $count أسعار',
      two: 'تطبيق سعرين',
      one: 'تطبيق سعر واحد',
      zero: 'تطبيق',
    );
    return '$_temp0';
  }

  @override
  String get pricesApplied => 'تم تحديث الأسعار';

  @override
  String get boughtInUsd => 'مشترى بالدولار';

  @override
  String get openRates => 'تغيير سعر الدولار';

  @override
  String get navClose => 'المصاريف وإغلاق اليوم';

  @override
  String get todaySales => 'مبيعات اليوم';

  @override
  String salesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بيع',
      many: '$count بيعاً',
      few: '$count مبيعات',
      two: 'بيعان',
      one: 'بيع واحد',
      zero: 'لا مبيعات',
    );
    return '$_temp0';
  }

  @override
  String get expectedCash => 'النقد المتوقع';

  @override
  String get needsDetails => 'تحتاج تفاصيل';

  @override
  String needsDetailsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دواء يحتاج تفاصيل',
      many: '$count دواءً يحتاج تفاصيل',
      few: '$count أدوية تحتاج تفاصيل',
      two: 'دواءان يحتاجان تفاصيل',
      one: 'دواء واحد يحتاج تفاصيل',
      zero: 'لا أدوية تحتاج تفاصيل',
    );
    return '$_temp0';
  }

  @override
  String get needsDetailsHint =>
      'أُضيفت بسرعة. أكمل الاسم العلمي والتركيز والشكل.';

  @override
  String get noNeedsDetails => 'كل الأدوية مكتملة التفاصيل';

  @override
  String get dayClosed => 'تم إغلاق اليوم';

  @override
  String get dayOpen => 'لم يُغلق اليوم بعد';

  @override
  String get customersOwe => 'ديون الزبائن';

  @override
  String get owedToSuppliers => 'المستحق للموردين';

  @override
  String get tabSuppliers => 'الموردون';

  @override
  String get tabCustomers => 'الزبائن';

  @override
  String get searchParties => 'ابحث بالاسم أو الهاتف';

  @override
  String get noSuppliers => 'لا يوجد موردون بعد';

  @override
  String get noCustomers => 'لا يوجد زبائن بعد';

  @override
  String get balance => 'الرصيد';

  @override
  String get settled => 'مسدَّد';

  @override
  String get inCredit => 'له رصيد';

  @override
  String lastPaymentOn(String date) {
    return 'آخر دفعة $date';
  }

  @override
  String get noPayments => 'لا دفعات بعد';

  @override
  String get editDetails => 'تعديل البيانات';

  @override
  String get supplierKind => 'النوع';

  @override
  String get kindWholesaler => 'مذخر';

  @override
  String get kindCompany => 'شركة';

  @override
  String get kindOther => 'أخرى';

  @override
  String get creditLimit => 'حد الدين';

  @override
  String get creditLimitHint => 'اتركه فارغاً بلا حد';

  @override
  String get note => 'ملاحظة';

  @override
  String get name => 'الاسم';

  @override
  String get paySupplier => 'دفع للمورد';

  @override
  String get receivePayment => 'استلام دفعة';

  @override
  String get amount => 'المبلغ';

  @override
  String get methodCash => 'نقداً';

  @override
  String get methodTransfer => 'تحويل';

  @override
  String get paymentSaved => 'تم تسجيل الدفعة';

  @override
  String get statement => 'كشف الحساب';

  @override
  String get noStatement => 'لا توجد حركات بعد';

  @override
  String stPurchase(String ref) {
    return 'فاتورة $ref';
  }

  @override
  String stSaleOnAccount(String ref) {
    return 'بيع بالدين $ref';
  }

  @override
  String stReturned(String ref) {
    return 'إرجاع $ref';
  }

  @override
  String get stPayment => 'دفعة';

  @override
  String get stAdjust => 'تسوية';

  @override
  String get sendReminder => 'تذكير واتساب';

  @override
  String get noPhone => 'أضف رقم هاتف أولاً';

  @override
  String get whatsappFailed => 'تعذّر فتح واتساب';

  @override
  String get overLimit => 'تجاوز حد الدين';

  @override
  String creditLimitConfirm(String name, String amount, String limit) {
    return 'سيصبح دين $name $amount، أعلى من حد الدين $limit. هل تريد البيع بالدين رغم ذلك؟';
  }

  @override
  String get problemAmount => 'أدخل مبلغاً أكبر من صفر';

  @override
  String get problemName => 'أدخل الاسم';

  @override
  String get expenses => 'المصاريف';

  @override
  String get addExpense => 'إضافة مصروف';

  @override
  String get noExpenses => 'لا مصاريف اليوم';

  @override
  String get expRent => 'إيجار';

  @override
  String get expSalary => 'رواتب';

  @override
  String get expGenerator => 'المولّدة';

  @override
  String get expElectricity => 'الكهرباء';

  @override
  String get expOther => 'أخرى';

  @override
  String get fromCash => 'مدفوع من الصندوق';

  @override
  String get salesCash => 'مبيعات نقدية';

  @override
  String get salesAccount => 'مبيعات بالدين';

  @override
  String get salesCard => 'مبيعات بالبطاقة';

  @override
  String get refundsLabel => 'المبالغ المُرجعة';

  @override
  String get customerPayments => 'مقبوضات من الزبائن';

  @override
  String get supplierPayments => 'مدفوعات للموردين';

  @override
  String get netSales => 'صافي المبيعات';

  @override
  String get costOfGoods => 'كلفة البضاعة';

  @override
  String get grossProfit => 'الربح الإجمالي';

  @override
  String get netProfit => 'صافي الربح';

  @override
  String get countedCash => 'النقد المعدود';

  @override
  String get difference => 'الفرق';

  @override
  String get closeDay => 'إغلاق اليوم';

  @override
  String closeDayConfirm(String date, String amount) {
    return 'إغلاق يوم $date بنقد معدود $amount؟ تُحفظ المجاميع كما هي الآن.';
  }

  @override
  String dayClosedAt(String time) {
    return 'أُغلق الساعة $time';
  }

  @override
  String get closeSaved => 'تم إغلاق اليوم';

  @override
  String get recentCloses => 'آخر الإغلاقات';

  @override
  String get cashOver => 'زيادة';

  @override
  String get cashShort => 'نقص';

  @override
  String get dayTotals => 'المجاميع';

  @override
  String get cashDrawer => 'الصندوق';

  @override
  String get usersRoles => 'المستخدمون والصلاحيات';

  @override
  String get rolesOffHint =>
      'مستخدم واحد. فعّلها لإضافة موظفين برموزهم الخاصة.';

  @override
  String get enableRoles => 'تفعيل الصلاحيات';

  @override
  String get disableRoles => 'إيقاف الصلاحيات';

  @override
  String get disableRolesConfirm =>
      'إيقاف الصلاحيات؟ سيعمل الجميع باسم المالك بدون رمز.';

  @override
  String get ownerName => 'اسم المالك';

  @override
  String get pin => 'الرمز السري';

  @override
  String get pinRepeat => 'أعد الرمز';

  @override
  String get pinHint => 'من 4 إلى 8 أرقام';

  @override
  String get pinMismatch => 'الرمزان غير متطابقين';

  @override
  String get wrongPin => 'رمز خاطئ';

  @override
  String get roleOwner => 'المالك';

  @override
  String get roleClerk => 'موظف';

  @override
  String get addUser => 'إضافة مستخدم';

  @override
  String get changePin => 'تغيير الرمز';

  @override
  String get deactivate => 'إيقاف';

  @override
  String get activate => 'تفعيل';

  @override
  String get inactive => 'موقوف';

  @override
  String get switchUser => 'تبديل المستخدم';

  @override
  String get whoIsWorking => 'من يعمل الآن؟';

  @override
  String enterPin(String name) {
    return 'رمز $name';
  }

  @override
  String get signIn => 'دخول';

  @override
  String get ownerOnly => 'هذا للمالك فقط';

  @override
  String get quickAdd => 'إضافة سريعة';

  @override
  String get quickAddHint => 'أكمل الباقي لاحقاً من قائمة تحتاج تفاصيل.';

  @override
  String get packPrice => 'سعر العلبة';

  @override
  String get packSize => 'الوحدات في العلبة';

  @override
  String get packSizeHint => '1 تعني تُباع كاملة';

  @override
  String get medicineAdded => 'تمت إضافة الدواء';

  @override
  String unknownCode(String code) {
    return 'الباركود $code غير موجود';
  }

  @override
  String get unknownCodeHint =>
      'أضفه كدواء جديد أو اربطه بدواء موجود، وسيُعرف في المرة القادمة.';

  @override
  String get addNewMedicine => 'إضافة دواء جديد';

  @override
  String get linkToExisting => 'ربط بدواء موجود';

  @override
  String codeLinked(String name) {
    return 'تم ربط الباركود بـ$name';
  }

  @override
  String get codeInUse => 'هذا الباركود لدواء آخر';

  @override
  String get scanHint => 'امسح أو اكتب الباركود';

  @override
  String get scanFilled => 'تمت التعبئة من رمز العلبة';

  @override
  String get packsOnHand => 'العلب الموجودة الآن';

  @override
  String get packsOnHandHint => 'اختياري، لتتمكن من بيعه فوراً.';

  @override
  String get costPerPack => 'كلفة العلبة';

  @override
  String get costPerPackHint => 'اتركه فارغاً إن لم تعرفه، فيُعتمد سعر العلبة.';

  @override
  String get problemExpiryRequired => 'اختر تاريخ انتهاء العلب الموجودة';

  @override
  String get closeSavedBackup => 'أُغلق اليوم وحُفظت نسخة احتياطية.';

  @override
  String get closeSavedBackupFailed =>
      'أُغلق اليوم، لكن فشل حفظ النسخة الاحتياطية. جرّب «نسخ احتياطي الآن» من الإعدادات.';

  @override
  String get backupTitle => 'النسخ الاحتياطية';

  @override
  String get backupNone =>
      'لا توجد نسخة بعد. تُحفظ نسخة كل مرة تُغلق فيها اليوم.';

  @override
  String get backupNow => 'نسخ احتياطي الآن';

  @override
  String get backupSaved => 'حُفظت النسخة الاحتياطية';

  @override
  String get backupFailed => 'فشل حفظ النسخة الاحتياطية';

  @override
  String backupLast(String when) {
    return 'آخر نسخة: $when';
  }

  @override
  String backupKept(String count) {
    return 'تُحفظ آخر $count نسخة على هذا الجهاز.';
  }

  @override
  String get activationTitle => 'تفعيل مدير الصيدلية';

  @override
  String get activationHint =>
      'أرسل رمز الجهاز هذا إلينا بالهاتف أو واتساب، وستصلك رسالة فيها رمز التفعيل.';

  @override
  String get activationCode => 'رمز التفعيل';

  @override
  String get activationCodeHint => 'الصقه كما وصلك؛ الشرطات والمسافات لا تهم.';

  @override
  String get activationOtherDevice =>
      'هذا الرمز صادر لجهاز آخر. أرسل لنا رمز الجهاز الظاهر أعلاه.';

  @override
  String get activationBadCode => 'هذا الرمز غير صالح. تأكد من نسخه كاملاً.';

  @override
  String get activationUnreadable => 'هذا لا يبدو رمز تفعيل.';

  @override
  String get tryDemo => 'جرّب النسخة التجريبية';

  @override
  String setupTitle(String name) {
    return 'أهلاً بك، $name';
  }

  @override
  String get setupChoose =>
      'هل هذه صيدلية جديدة على التطبيق، أم أنك تنتقل من جهاز آخر؟';

  @override
  String get setupNew => 'بدء صيدلية جديدة';

  @override
  String get setupRestore => 'الاستعادة من نسخة احتياطية';

  @override
  String get setupOwnerTitle => 'رمز المالك';

  @override
  String get ownerPinHint =>
      'هذا الرمز يفتح بيانات الصيدلية كل صباح. اختر من ٦ إلى ٨ أرقام لا يعرفها غيرك.';

  @override
  String get secureExistingTitle => 'احمِ بياناتك';

  @override
  String get secureExistingHint => 'بياناتك محفوظة. من الآن ستُفتح برمز.';

  @override
  String get pharmacyName => 'اسم الصيدلية';

  @override
  String get pharmacyNameRequired => 'أدخل اسم الصيدلية';

  @override
  String get ownerPin => 'رمز المالك';

  @override
  String get newOwnerPin => 'رمز المالك الجديد';

  @override
  String get pinAgain => 'الرمز مرة أخرى';

  @override
  String get ownerPinRule => 'يجب أن يكون الرمز من ٦ إلى ٨ أرقام';

  @override
  String get next => 'التالي';

  @override
  String get back => 'رجوع';

  @override
  String get backupPasswordTitle => 'كلمة سر النسخ الاحتياطي';

  @override
  String get backupPasswordHint =>
      'تُفتح النسخ الاحتياطية بهذه الكلمة على أي جهاز. استخدم ٨ أحرف على الأقل، واكتبها على ورقة واحفظها بعيداً عن الجهاز.';

  @override
  String get backupPassword => 'كلمة سر النسخ الاحتياطي';

  @override
  String get passwordAgain => 'كلمة السر مرة أخرى';

  @override
  String get backupPasswordRule => 'استخدم ٨ أحرف على الأقل';

  @override
  String get passwordMismatch => 'كلمتا السر غير متطابقتين';

  @override
  String get backupPasswordWrote => 'كتبت كلمة سر النسخ الاحتياطي على ورقة';

  @override
  String get backupPasswordWriteDown =>
      'اكتب كلمة السر أولاً ثم ضع علامة في المربع';

  @override
  String get masterKeyNotice =>
      'للعلم: يحتفظ صانع التطبيق بمفتاح استرداد يمكنه فتح بياناتك إن نسيت الرمز وكلمة السر. لا يُستخدم إلا للاسترداد والدعم وبإذنك.';

  @override
  String get finishSetup => 'إنهاء';

  @override
  String get working => 'جارٍ العمل…';

  @override
  String get restoreTitle => 'الاستعادة من نسخة احتياطية';

  @override
  String get restoreHint =>
      'اختر ملف نسخة احتياطية (.phbk)، مثلاً من ذاكرة USB أو من تنزيلات واتساب.';

  @override
  String get backupFile => 'ملف نسخة احتياطية';

  @override
  String get chooseBackupFile => 'اختر ملف النسخة';

  @override
  String get chooseAnother => 'اختر ملفاً آخر';

  @override
  String backupMadeOn(String date, String time) {
    return 'نسخة محفوظة في $date الساعة $time';
  }

  @override
  String get useRecoveryKey => 'لدي مفتاح استرداد بدل كلمة السر';

  @override
  String get recoveryKey => 'مفتاح الاسترداد';

  @override
  String get restoreNewPin => 'اختر رمز المالك لهذا الجهاز.';

  @override
  String get recoveryNewPassword => 'اختر كلمة سر جديدة للنسخ الاحتياطي.';

  @override
  String get restoreNow => 'استعادة';

  @override
  String get restoreDamaged => 'هذا الملف ليس نسخة احتياطية أو أنه تالف.';

  @override
  String get restoreNewerApp =>
      'هذه النسخة من إصدار أحدث للتطبيق. حدّث التطبيق أولاً.';

  @override
  String get restoreNeedsRecovery =>
      'هذه النسخة بلا كلمة سر. استخدم مفتاح استرداد.';

  @override
  String get backupPasswordWrong => 'كلمة سر النسخ الاحتياطي غير صحيحة';

  @override
  String get recoveryKeyWrong => 'مفتاح الاسترداد هذا لا يفتح البيانات';

  @override
  String get unlockHint => 'أدخل رمز المالك لفتح بيانات الصيدلية.';

  @override
  String get unlock => 'فتح';

  @override
  String get pinWrong => 'رمز غير صحيح';

  @override
  String get pinWaitBeforeRetry => 'محاولات خاطئة كثيرة. انتظر ٣٠ ثانية.';

  @override
  String get forgotPin => 'نسيت الرمز؟';

  @override
  String get recoveryHint =>
      'أرسل طلب الاسترداد هذا إلى صانع التطبيق عبر واتساب، وستصلك رسالة فيها مفتاح استرداد. بعدها تحصل بياناتك على مفتاح جديد ورمز جديد.';

  @override
  String get recoverData => 'استرداد';

  @override
  String get securityTitle => 'الأمان';

  @override
  String get changeOwnerPin => 'تغيير رمز المالك';

  @override
  String get changeBackupPassword => 'تغيير كلمة سر النسخ الاحتياطي';

  @override
  String get currentPin => 'الرمز الحالي';

  @override
  String get secretChanged => 'تم الحفظ';

  @override
  String get lockNow => 'قفل الآن';

  @override
  String get restoreFromBackup => 'الاستعادة من نسخة احتياطية';

  @override
  String get restoreReplaceWarning =>
      'الاستعادة تستبدل كل بيانات هذا الجهاز بالنسخة. تُحفظ البيانات الحالية جانباً حتى الاستعادة التالية.';

  @override
  String get saveBackupCopy => 'حفظ نسخة';

  @override
  String get backupCopySaved => 'حُفظت النسخة';

  @override
  String get backupReminder =>
      'لم تُنقل أي نسخة احتياطية خارج هذا الجهاز منذ أكثر من أسبوع. احفظ نسخة على ذاكرة USB أو أرسلها لنفسك.';

  @override
  String get demoBanner =>
      'نسخة تجريبية: بيانات وهمية، ولا يُحفظ شيء لصيدلية حقيقية.';

  @override
  String get exitDemo => 'الخروج من التجربة';

  @override
  String get logo => 'الشعار';

  @override
  String get chooseLogo => 'اختر شعاراً';

  @override
  String get westernDigits => 'أرقام غربية (123)';

  @override
  String get removeLogo => 'إزالة الشعار';

  @override
  String get logoUnreadable =>
      'تعذّرت قراءة هذه الصورة. استخدم ملف PNG أو JPG.';

  @override
  String get recoverySheet => 'ورقة الاسترداد';

  @override
  String get recoverySheetHint =>
      'احفظ ورقة الاسترداد واطبعها واكتب كلمة السر عليها بخط يدك. الملف نفسه لا يحتوي على كلمة السر.';

  @override
  String get recoverySheetSave => 'حفظ ورقة الاسترداد';

  @override
  String get recoverySheetDevice => 'رمز الجهاز:';

  @override
  String get recoverySheetKeep =>
      'احتفظ بهذه الورقة في مكان آمن بعيداً عن الجهاز. من يملك كلمة السر وملف نسخة احتياطية يستطيع فتح بيانات الصيدلية.';

  @override
  String get recoverySheetHow => 'إذا تعطّل الجهاز أو فُقد';

  @override
  String get recoverySheetStep1 =>
      'ثبّت التطبيق على الجهاز الجديد وأرسل لنا رمز الجهاز لتحصل على رمز تفعيل جديد.';

  @override
  String get recoverySheetStep2 =>
      'اختر «الاستعادة من نسخة احتياطية» ثم حدّد أحدث ملف ‎.phbk.';

  @override
  String get recoverySheetStep3 =>
      'أدخل كلمة سر النسخ الاحتياطي المكتوبة في هذه الورقة.';

  @override
  String get recoverySheetLost =>
      'فقدت كلمة السر؟ تواصل مع صانع التطبيق ليرسل لك مفتاح استرداد.';

  @override
  String get setupPrinterTitle => 'طابعة الوصولات';

  @override
  String get setupPrinterHint =>
      'تم حفظ كل شيء. جرّب الطابعة الآن أو اضبطها لاحقاً من الإعدادات.';

  @override
  String get openApp => 'فتح التطبيق';

  @override
  String get medicineLibrary => 'مكتبة الأدوية';

  @override
  String get noLibrary => 'لا توجد مكتبة أدوية بعد';

  @override
  String get noLibraryHint =>
      'حمّل ملف المكتبة الذي استلمته، مثلاً من ذاكرة USB. بعدها تُضاف الأدوية الجديدة وتفاصيلها جاهزة.';

  @override
  String libraryVersion(String version, String count) {
    return 'الإصدار $version · عدد الأدوية $count';
  }

  @override
  String get libraryLoadFile => 'تحميل من ملف';

  @override
  String get libraryCheckOnline => 'التحقق عبر الإنترنت';

  @override
  String get librarySupportEnded =>
      'انتهت فترة الدعم، لذا توقفت التحديثات عبر الإنترنت. كل شيء آخر يستمر بالعمل.';

  @override
  String get libraryUpToDate => 'لديك أحدث إصدار من المكتبة';

  @override
  String libraryLoaded(String updated, String differences) {
    return 'تم تحميل المكتبة. أدوية محدّثة: $updated. للمراجعة: $differences.';
  }

  @override
  String get libraryUnreadable => 'هذا ليس ملف مكتبة أو أنه تالف.';

  @override
  String get libraryBadSignature =>
      'هذا الملف ليس منا أو تم تغييره، ولم يُحمّل.';

  @override
  String get libraryNewerFormat =>
      'هذه المكتبة تحتاج إلى إصدار أحدث من التطبيق.';

  @override
  String get libraryOlder => 'هذه المكتبة أقدم من الموجودة لديك.';

  @override
  String get libraryOffline =>
      'تعذّر التحقق من التحديثات. حاول عند توفر الإنترنت أو حمّل ملفاً.';

  @override
  String differencesTitle(String count) {
    return 'للمراجعة ($count)';
  }

  @override
  String get differencesHint =>
      'عدّلتَ هذه القيم وتغيّرت في المكتبة أيضاً. تبقى قيمك حتى تختار.';

  @override
  String get mineValue => 'قيمتك';

  @override
  String get libraryValue => 'المكتبة';

  @override
  String get keepMine => 'أبقِ قيمتي';

  @override
  String get takeLibrary => 'خذ قيمة المكتبة';

  @override
  String get keepAllMine => 'أبقِ كل قيمي';

  @override
  String get takeAllLibrary => 'خذ كل قيم المكتبة';

  @override
  String resolveAllConfirm(String count) {
    return 'هذا يحسم كل الاختلافات ($count) دفعة واحدة.';
  }

  @override
  String get officialPriceUnit => 'السعر الرسمي (للوحدة)';

  @override
  String get addFromLibrary => 'إضافة من المكتبة';

  @override
  String get librarySearch => 'الاسم أو الاسم العلمي أو الباركود';

  @override
  String get notInLibraryQuickAdd => 'غير موجود: إضافة سريعة';

  @override
  String get alreadyInStockList => 'هذا الدواء موجود في قائمة مخزونك';

  @override
  String get packPriceRequired => 'أدخل سعر العلبة';

  @override
  String get minPacksInvalid => 'أدخل الحد الأدنى كعدد صحيح من العلب';

  @override
  String get minPacks => 'الحد الأدنى للمخزون بالعلب (اختياري)';

  @override
  String referencePrice(String price) {
    return 'السعر المرجعي: $price';
  }

  @override
  String get instructionLabel => 'ملصق تعليمات الدواء';

  @override
  String get quickTemplates => 'قوالب سريعة';

  @override
  String get onceDaily => 'مرة في اليوم';

  @override
  String get twiceDailyAfterFood => 'مرتان في اليوم بعد الأكل';

  @override
  String get threeTimesDaily => 'ثلاث مرات في اليوم';

  @override
  String get patientOptional => 'اسم المريض (اختياري)';

  @override
  String get dose => 'الجرعة';

  @override
  String get doseHint => 'كما يكتبها الصيدلي';

  @override
  String get timeMorning => 'صباحاً';

  @override
  String get timeNoon => 'ظهراً';

  @override
  String get timeEvening => 'مساءً';

  @override
  String get timeNight => 'ليلاً';

  @override
  String get foodAny => 'الأكل: غير محدد';

  @override
  String get foodBefore => 'قبل الأكل';

  @override
  String get foodWith => 'مع الأكل';

  @override
  String get foodAfter => 'بعد الأكل';

  @override
  String get durationDays => 'عدد الأيام (اختياري)';

  @override
  String forDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'لمدة $n يوماً',
      few: 'لمدة $n أيام',
      two: 'لمدة يومين',
      one: 'لمدة يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get labelEmpty => 'اكتب جرعة أو وقتاً أو ملاحظة أولاً';

  @override
  String get saveAsMedicineDefault => 'حفظ لهذا الدواء';

  @override
  String get saveAsTemplate => 'حفظ كقالب';

  @override
  String get templateName => 'اسم القالب';

  @override
  String deleteTemplateConfirm(String title) {
    return 'حذف القالب «$title»؟';
  }

  @override
  String get labelForWhich => 'ملصق لأي دواء؟';

  @override
  String get demoPrintMark => 'تجريبي · ليس وصلاً حقيقياً';

  @override
  String get supportFile => 'ملف الدعم';

  @override
  String get supportFileHint =>
      'هذا كل ما في الملف: إصدارات وأخطاء، بلا زبائن أو أسعار أو مبيعات. أرسله إلى صانع التطبيق فقط.';

  @override
  String get yes => 'نعم';

  @override
  String get no => 'لا';

  @override
  String notInLibraryTitle(String count) {
    return 'لم تعد في المكتبة ($count)';
  }

  @override
  String get notInLibraryHint => 'تبقى في قائمة مخزونك كما هي.';

  @override
  String get printerHelpWindows =>
      '‏USB وبلوتوث: ثبّت الطابعة أو اقرنها في ويندوز أولاً، ثم اخترها هنا. هذا الاختيار يبقى على هذا الحاسوب.';

  @override
  String get printerInstalled => 'USB أو بلوتوث أو مشتركة';

  @override
  String get printerNetwork => 'شبكة (واي فاي أو سلك)';

  @override
  String get printerChoose => 'طابعة الوصولات في ويندوز';

  @override
  String get printerRefresh => 'البحث مجدداً';

  @override
  String get printerNoneInstalled => 'لا توجد طابعات مثبتة في ويندوز';

  @override
  String get printerOffline =>
      'الطابعة مطفأة أو غير متصلة. تحقق منها ثم اطبع مجدداً.';

  @override
  String get printerPaper => 'تحقق من ورق الطابعة وغطائها ثم اطبع مجدداً.';

  @override
  String get printerGone =>
      'هذه الطابعة لم تعد موجودة في ويندوز. اخترها مجدداً من الإعدادات.';

  @override
  String get printerRefused =>
      'تعذّر على ويندوز الإرسال إلى الطابعة. اطبع مجدداً أو أعد تشغيلها.';

  @override
  String get scanWithCamera => 'المسح بالكاميرا';

  @override
  String get scanLight => 'الإضاءة';

  @override
  String get scanAimPack => 'ضع باركود العلبة داخل الإطار';

  @override
  String get scanAimQr => 'ضع رمز QR الخاص بالتفعيل داخل الإطار';

  @override
  String get cameraDenied =>
      'لا يملك التطبيق إذن استخدام الكاميرا. اسمح به من إعدادات الجهاز ثم حاول مجدداً.';

  @override
  String get cameraInUse => 'تطبيق آخر يستخدم الكاميرا. أغلقه ثم حاول مجدداً.';

  @override
  String get cameraMissing =>
      'لم يتم العثور على كاميرا في هذا الجهاز. اكتب الرمز بدلاً من ذلك.';

  @override
  String get cameraFailed =>
      'توقفت الكاميرا عن العمل. حاول مجدداً أو اكتب الرمز بدلاً من ذلك.';

  @override
  String get scanRetry => 'حاول مجدداً';

  @override
  String get navSalesShort => 'المبيعات';

  @override
  String get navStockShort => 'المخزون';

  @override
  String get navMore => 'المزيد';

  @override
  String get cartNone => 'السلة فارغة';

  @override
  String get undo => 'تراجع';

  @override
  String get cartCleared => 'تم تفريغ السلة';

  @override
  String get quickAddChoice => 'الاسم والسعر وحجم العلبة فقط، والباقي لاحقاً.';

  @override
  String get addMedicineChoice =>
      'كل التفاصيل: الوحدات والباركود والحد الأدنى.';

  @override
  String get needsAttention => 'يحتاج انتباهك';

  @override
  String get allGood => 'لا شيء يحتاج انتباهك الآن';

  @override
  String get startSale => 'بيع جديد';

  @override
  String get chooseDate => 'اختر التاريخ';

  @override
  String get dateTime => 'التاريخ';

  @override
  String lineRemoved(String name) {
    return 'تم حذف $name';
  }

  @override
  String attentionReorder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دواء منخفض أو نافد',
      many: '$count دواءً منخفضاً أو نافداً',
      few: '$count أدوية منخفضة أو نافدة',
      two: 'دواءان منخفضان أو نافدان',
      one: 'دواء واحد منخفض أو نافد',
    );
    return '$_temp0';
  }

  @override
  String attentionExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة تنتهي خلال 30 يوماً',
      many: '$count دفعة تنتهي خلال 30 يوماً',
      few: '$count دفعات تنتهي خلال 30 يوماً',
      two: 'دفعتان تنتهيان خلال 30 يوماً',
      one: 'دفعة واحدة تنتهي خلال 30 يوماً',
    );
    return '$_temp0';
  }

  @override
  String attentionExpired(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة منتهية ما زالت في المخزون',
      many: '$count دفعة منتهية ما زالت في المخزون',
      few: '$count دفعات منتهية ما زالت في المخزون',
      two: 'دفعتان منتهيتان ما زالتا في المخزون',
      one: 'دفعة منتهية ما زالت في المخزون',
    );
    return '$_temp0';
  }

  @override
  String get saleStatus => 'الحالة';

  @override
  String get mostSold => 'الأكثر مبيعاً';

  @override
  String get commonItems => 'أدوية شائعة';

  @override
  String get cashReceived => 'المبلغ المستلم';

  @override
  String get changeDue => 'الباقي للزبون';

  @override
  String get cashMissing => 'ينقص';

  @override
  String get newOrder => 'طلبية جديدة';

  @override
  String get orderTemplates => 'قوالب الطلبيات';

  @override
  String get orderTemplatesHint =>
      'احفظ الطلبية التي تكررها وافتحها متى احتجتها.';

  @override
  String get addTemplate => 'إضافة قالب';

  @override
  String get customizeOrder => 'تخصيص';

  @override
  String get runningLow => 'على وشك النفاد';

  @override
  String get addItems => 'إضافة مواد';

  @override
  String get itemsSearchHint => 'ابحث أو اكتب أي شيء';

  @override
  String get orderNoLines => 'لا مواد في هذه الطلبية بعد';

  @override
  String get orderEmptyHint =>
      'حدد الأدوية من القائمة، أو اكتب أي شيء غير موجود فيها.';

  @override
  String get saveTemplateAction => 'حفظ القالب';

  @override
  String get templateNameNeeded => 'اكتب اسماً للقالب';

  @override
  String get orderTemplateSaved => 'تم حفظ القالب';

  @override
  String get leaveOrderConfirm =>
      'الخروج دون حفظ؟ ستفقد التغييرات على هذه الطلبية.';

  @override
  String get leave => 'خروج';

  @override
  String addTyped(String text) {
    return 'إضافة \"$text\" كما كُتبت';
  }

  @override
  String addSelected(int count) {
    return 'إضافة ($count)';
  }

  @override
  String lowInTemplate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مادة منخفضة',
      few: '$count مواد منخفضة',
      two: 'مادتان منخفضتان',
      one: 'مادة واحدة منخفضة',
    );
    return '$_temp0';
  }
}
