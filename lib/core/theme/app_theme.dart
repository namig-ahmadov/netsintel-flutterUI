import 'package:flutter/material.dart';

class StatusColors extends ThemeExtension<StatusColors> {
  final Color critical;
  final Color warning;
  final Color info;

  const StatusColors({
    required this.critical,
    required this.warning,
    required this.info,
  });

  @override
  StatusColors copyWith({Color? critical, Color? warning, Color? info}) {
    return StatusColors(
      critical: critical ?? this.critical,
      warning: warning ?? this.warning,
      info: info ?? this.info,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      critical: Color.lerp(critical, other.critical, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF090D16),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF38BDF8),
        secondary: Color(0xFF818CF8),
        error: Color(0xFFEF4444),
        surface: Color(0xFF111827),
      ),
      fontFamily: 'monospace',
      cardTheme: CardThemeData(
        color: const Color(0xFF111827),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF1F2937), width: 1.2),
        ),
      ),
      extensions: const <ThemeExtension<dynamic>>[
        StatusColors(
          critical: Color(0xFFEF4444),
          warning: Color(0xFFF59E0B),
          info: Color(0xFF38BDF8),
        ),
      ],
    );
  }
}
