import 'package:material_ui/material_ui.dart';

/// Design tokens, mirroring design/css/tokens.css. Change both together.
class PmTokens {
  const PmTokens._({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.text2,
    required this.text3,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  static const light = PmTokens._(
    bg: Color(0xFFF4F6F8),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF2F4F7),
    surface3: Color(0xFFE9EDF2),
    border: Color(0xFFE3E7ED),
    borderStrong: Color(0xFFCDD4DE),
    text: Color(0xFF0F1728),
    text2: Color(0xFF475467),
    text3: Color(0xFF667085),
    success: Color(0xFF0B7F3F),
    warning: Color(0xFFB45309),
    danger: Color(0xFFD92D20),
    info: Color(0xFF1D63D8),
  );

  static const dark = PmTokens._(
    bg: Color(0xFF0A0E13),
    surface: Color(0xFF11161D),
    surface2: Color(0xFF171E27),
    surface3: Color(0xFF1E2732),
    border: Color(0xFF232D3A),
    borderStrong: Color(0xFF334051),
    text: Color(0xFFE8EDF4),
    text2: Color(0xFFA7B1C0),
    text3: Color(0xFF8693A5),
    success: Color(0xFF2FCA73),
    warning: Color(0xFFF5A524),
    danger: Color(0xFFFF5C5F),
    info: Color(0xFF5B9BFF),
  );

  final Color bg, surface, surface2, surface3, border, borderStrong;
  final Color text, text2, text3;
  final Color success, warning, danger, info;

  /// Default accent (teal) and the presets offered in settings.
  static const defaultAccent = Color(0xFF0D9488);
  static const accentPresets = <Color>[
    Color(0xFF0D9488),
    Color(0xFF059669),
    Color(0xFF0284C7),
    Color(0xFF2563EB),
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFFC026D3),
    Color(0xFFDB2777),
    Color(0xFFE11D48),
    Color(0xFFEA580C),
    Color(0xFFD97706),
    Color(0xFF65A30D),
    Color(0xFF0F766E),
    Color(0xFF475569),
    Color(0xFF1E3A8A),
    Color(0xFF7F1D1D),
  ];

  /// Spacing steps in logical pixels before density scaling.
  static const s1 = 4.0,
      s2 = 8.0,
      s3 = 12.0,
      s4 = 16.0,
      s5 = 20.0,
      s6 = 24.0,
      s8 = 32.0,
      s10 = 40.0;

  /// Bundled with the app (pubspec.yaml); it has Arabic and Latin letters.
  static const font = 'IBM Plex Sans Arabic';
  static const fallbackFonts = ['Segoe UI', 'Noto Sans Arabic', 'Tahoma'];
}
