import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'common.dart';

/// Language, digits, dark mode and text size. Used in setup and Settings.
class AppearanceControls extends StatelessWidget {
  const AppearanceControls({
    super.key,
    required this.prefs,
    required this.onChanged,
  });

  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Wraps under the label on a narrow phone.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(l.language, style: Theme.of(context).textTheme.bodyLarge),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ar', label: Text('العربية')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {prefs.locale.languageCode},
                  onSelectionChanged: (s) =>
                      onChanged(prefs.copyWith(locale: Locale(s.first))),
                ),
              ],
            ),
          ),
        ),
        // Only Arabic has a choice of digits.
        if (prefs.locale.languageCode == 'ar')
          SwitchListTile(
            key: const Key('western-digits'),
            title: Text(l.westernDigits),
            value: prefs.westernDigits,
            onChanged: (v) => onChanged(prefs.copyWith(westernDigits: v)),
          ),
        SwitchListTile(
          key: const Key('dark-mode'),
          title: Text(l.darkMode),
          value: prefs.mode == ThemeMode.dark,
          onChanged: (v) => onChanged(
            prefs.copyWith(mode: v ? ThemeMode.dark : ThemeMode.light),
          ),
        ),
        SwitchListTile(
          title: Text(l.largeText),
          value: prefs.textScale > 1,
          onChanged: (v) => onChanged(prefs.copyWith(textScale: v ? 1.2 : 1)),
        ),
      ],
    );
  }
}
