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
}
