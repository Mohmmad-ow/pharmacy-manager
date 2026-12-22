import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../common/common.dart';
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
}) async {
  final l = context.l10n;
  final html = recoverySheetHtml(
    l,
    pharmacyName: pharmacyName,
    deviceCode: deviceCode,
    date: context.fmt.date(DateTime.now()),
  );
  const name = 'recovery-sheet.html';
  if (Platform.isAndroid || Platform.isIOS) {
    final f = File(p.join((await getTemporaryDirectory()).path, name));
    await f.writeAsString(html, flush: true);
    final r = await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path, mimeType: 'text/html')]),
    );
    return r.status == ShareResultStatus.success;
  }
  final loc = await getSaveLocation(suggestedName: name);
  if (loc == null) return false;
  await File(loc.path).writeAsString(html, flush: true);
  return true;
}
