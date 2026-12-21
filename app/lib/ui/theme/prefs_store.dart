import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Language, digits and look, kept in a small file on this device so the
/// screens before unlocking already use them.
class PrefsStore {
  PrefsStore(this.file);
  final File file;

  Future<ThemePrefs> read() async {
    try {
      final m = jsonDecode(await file.readAsString()) as Map<String, Object?>;
      return ThemePrefs(
        locale: Locale(m['locale'] as String? ?? 'ar'),
        mode: m['dark'] == true ? ThemeMode.dark : ThemeMode.light,
        textScale: (m['text_scale'] as num?)?.toDouble() ?? 1,
        westernDigits: m['western_digits'] == true,
      );
    } on Object {
      return const ThemePrefs();
    }
  }

  Future<void> write(ThemePrefs p) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'locale': p.locale.languageCode,
        'dark': p.mode == ThemeMode.dark,
        'text_scale': p.textScale,
        'western_digits': p.westernDigits,
      }),
      flush: true,
    );
  }
}
