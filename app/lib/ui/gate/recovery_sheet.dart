import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../common/common.dart';
import '../common/save_file.dart';
import '../l10n/app_localizations.dart';

/// The recovery sheet (F02): a page to print, with a blank line where the
/// owner writes the backup password by hand. It never holds a secret itself,
/// so the file is safe to leave on the device or send to a print shop.
String recoverySheetHtml(
  AppLocalizations l, {
  required String pharmacyName,
  required String deviceCode,
  required String date,
}) {
  final esc = const HtmlEscape().convert;
  final rtl = l.localeName.startsWith('ar');
  String blank(String label) =>
      '<p class="label">${esc(label)}</p><div class="line"></div>';
  return '''
<!DOCTYPE html>
<html lang="${rtl ? 'ar' : 'en'}" dir="${rtl ? 'rtl' : 'ltr'}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(l.recoverySheet)}</title>
<style>
body { font: 16px/1.6 "Segoe UI", Tahoma, sans-serif; max-width: 640px; margin: 40px auto; padding: 0 20px; color: #000; background: #fff; }
.label { margin: 28px 0 0; font-weight: 700; }
.line { border-bottom: 2px solid #000; height: 48px; }
bdi { font-family: Consolas, monospace; }
</style>
</head>
<body>
<h1>${esc(l.recoverySheet)}</h1>
<p><strong>${esc(pharmacyName)}</strong><br>${esc(date)}<br>${esc(l.recoverySheetDevice)} <bdi dir="ltr">${esc(deviceCode)}</bdi></p>
<p>${esc(l.recoverySheetKeep)}</p>
${blank(l.backupPassword)}
<h2>${esc(l.recoverySheetHow)}</h2>
<ol>
<li>${esc(l.recoverySheetStep1)}</li>
<li>${esc(l.recoverySheetStep2)}</li>
<li>${esc(l.recoverySheetStep3)}</li>
</ol>
<p>${esc(l.recoverySheetLost)}</p>
</body>
</html>
''';
}

/// Saves the sheet to print: "Save as" on Windows, the share sheet on
/// Android. Returns false when the owner cancelled.
Future<bool> saveRecoverySheet(
  BuildContext context, {
  required String pharmacyName,
  required String deviceCode,
}) {
  final l = context.l10n;
  final html = recoverySheetHtml(
    l,
    pharmacyName: pharmacyName,
    deviceCode: deviceCode,
    date: context.fmt.date(DateTime.now()),
  );
  return saveTextFile('recovery-sheet.html', html, mimeType: 'text/html');
}
