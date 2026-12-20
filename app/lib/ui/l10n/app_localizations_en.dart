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
}
