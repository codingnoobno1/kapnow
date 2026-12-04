import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// kapson.com colours: ink, stone, and gold. Two finished palettes, not a seed wash.
@immutable
class KapsonPalette extends ThemeExtension<KapsonPalette> {
  const KapsonPalette({
    required this.ink,
    required this.inkSoft,
    required this.stone,
    required this.studio,
    required this.gold,
    required this.muted,
    required this.line,
    required this.onInk,
    required this.canvas,
  });

  final Color ink;
  final Color inkSoft;
  final Color stone;
  final Color studio;
  final Color gold;
  final Color muted;
  final Color line;
  final Color onInk;
  final Color canvas;

  static const atelier = KapsonPalette(
    ink: Color(0xFF111111),
    inkSoft: Color(0xFF3F3F42),
    stone: Color(0xFFF8F7F4),
    studio: Color(0xFFF2F1ED),
    gold: Color(0xFF9C7A3C),
    muted: Color(0xFF717176),
    line: Color(0xFFE7E5E0),
    onInk: Color(0xFFFFFFFF),
    canvas: Color(0xFFFFFFFF),
  );

  static const night = KapsonPalette(
    ink: Color(0xFFF4F1EA),
    inkSoft: Color(0xFFC8C4BC),
    stone: Color(0xFF1A1A1C),
    studio: Color(0xFF242426),
    gold: Color(0xFFC6A15A),
    muted: Color(0xFF9A9AA0),
    line: Color(0xFF343438),
    onInk: Color(0xFF111111),
    canvas: Color(0xFF111113),
  );

  @override
  KapsonPalette copyWith({
    Color? ink,
    Color? inkSoft,
    Color? stone,
    Color? studio,
    Color? gold,
    Color? muted,
    Color? line,
    Color? onInk,
    Color? canvas,
  }) =>
      KapsonPalette(
        ink: ink ?? this.ink,
        inkSoft: inkSoft ?? this.inkSoft,
        stone: stone ?? this.stone,
        studio: studio ?? this.studio,
        gold: gold ?? this.gold,
        muted: muted ?? this.muted,
        line: line ?? this.line,
        onInk: onInk ?? this.onInk,
        canvas: canvas ?? this.canvas,
      );

  @override
  KapsonPalette lerp(ThemeExtension<KapsonPalette>? other, double t) {
    if (other is! KapsonPalette) return this;
    return KapsonPalette(
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      stone: Color.lerp(stone, other.stone, t)!,
      studio: Color.lerp(studio, other.studio, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
    );
  }
}

extension KapsonPaletteContext on BuildContext {
  KapsonPalette get kapson => Theme.of(this).extension<KapsonPalette>() ?? KapsonPalette.atelier;
}

abstract final class KapsonTheme {
  static ThemeData of(KapsonPalette palette) {
    final dark = palette.canvas.computeLuminance() < 0.2;
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: palette.ink,
      onPrimary: palette.onInk,
      secondary: palette.gold,
      onSecondary: palette.onInk,
      error: const Color(0xFF9B2C2C),
      onError: Colors.white,
      surface: palette.canvas,
      onSurface: palette.ink,
      onSurfaceVariant: palette.muted,
      outline: palette.line,
      outlineVariant: palette.line,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: palette.canvas);
    final text = base.textTheme.apply(bodyColor: palette.ink, displayColor: palette.ink);
    return base.copyWith(
      extensions: [palette],
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontFamily: 'Georgia', fontWeight: FontWeight.w500, letterSpacing: -0.4),
        titleLarge: text.titleLarge?.copyWith(fontFamily: 'Georgia', fontWeight: FontWeight.w500),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.4, color: palette.inkSoft),
        labelSmall: text.labelSmall?.copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w600, color: palette.gold, fontSize: 11),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge?.copyWith(fontFamily: 'Georgia', color: palette.ink, fontSize: 22),
      ),
      dividerColor: palette.line,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.ink,
          foregroundColor: palette.onInk,
          minimumSize: const Size(64, 48),
          shape: const RoundedRectangleBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.3),
        ),
      ),
    );
  }
}

class ThemeChoice extends Equatable {
  const ThemeChoice({this.night = false});

  final bool night;
  KapsonPalette get palette => night ? KapsonPalette.night : KapsonPalette.atelier;

  @override
  List<Object?> get props => [night];
}

sealed class ThemeEvent extends Equatable {
  const ThemeEvent();

  @override
  List<Object?> get props => [];
}

class ThemeToggled extends ThemeEvent {
  const ThemeToggled();
}

class ThemeBloc extends Bloc<ThemeEvent, ThemeChoice> {
  ThemeBloc() : super(const ThemeChoice()) {
    on<ThemeToggled>((event, emit) => emit(ThemeChoice(night: !state.night)));
  }
}
