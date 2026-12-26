// The Arabic font travels with the app (issue #7).
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/ui/printing/print_preview.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';
import 'package:pharmacy_manager/ui/theme/tokens.dart';

void main() {
  testWidgets('the app and its receipts use the bundled font', (t) async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final family = manifest.cast<Map<String, dynamic>>().singleWhere(
      (f) => f['family'] == PmTokens.font,
    );
    expect(family['fonts'], hasLength(3));
    for (final f in family['fonts'] as List) {
      final data = await rootBundle.load((f as Map)['asset'] as String);
      expect(data.lengthInBytes, greaterThan(100000));
    }
    expect(
      await rootBundle.loadString('assets/fonts/OFL.txt'),
      contains('SIL OPEN FONT LICENSE'),
    );

    for (final locale in const [Locale('ar'), Locale('en')]) {
      final theme = buildTheme(ThemePrefs(locale: locale), Brightness.light);
      expect(theme.textTheme.bodyMedium!.fontFamily, PmTokens.font);
    }
    late TextStyle receipt;
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: ReceiptPaper(
          child: Builder(
            builder: (c) {
              receipt = DefaultTextStyle.of(c).style;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(receipt.fontFamily, PmTokens.font);
  });
}
