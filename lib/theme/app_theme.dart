import 'package:material_ui/material_ui.dart';

/// Cores que não mudam entre modo claro e escuro.
class AppColors {
  static const accent = Color(0xFFE60023);

  /// Opções de cor para a borda da foto de perfil.
  static const borderOptions = <Color>[
    Colors.white,
    Color(0xFF2D2D2D),
    accent,
    Color(0xFFFF7A00),
    Color(0xFFFFC400),
    Color(0xFF2ECC40),
    Color(0xFF00B8D9),
    Color(0xFF2962FF),
    Color(0xFF9C27B0),
    Color(0xFFFF4FA3),
  ];
}

/// Cores que mudam com o tema. Use `AppPalette.of(context)`.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.text,
    required this.textMuted,
    required this.border,
    this.accent = AppColors.accent,
  });

  final Color background;
  final Color surface;
  final Color text;
  final Color textMuted;
  final Color border;

  /// Cor de destaque (padrão vermelho; pode ser trocada na loja).
  final Color accent;

  static const light = AppPalette(
    background: Color(0xFFEDEDED),
    surface: Colors.white,
    text: Color(0xFF2D2D2D),
    textMuted: Color(0xFF8A8A8A),
    border: Color(0xFFD6D6D6),
  );

  static const dark = AppPalette(
    background: Color(0xFF2D2D2D),
    surface: Color(0xFF3A3A3A),
    text: Color(0xFFF2F2F2),
    textMuted: Color(0xFFA8A8A8),
    border: Color(0xFF555555),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>()!;

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? text,
    Color? textMuted,
    Color? border,
    Color? accent,
  }) => AppPalette(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    text: text ?? this.text,
    textMuted: textMuted ?? this.textMuted,
    border: border ?? this.border,
    accent: accent ?? this.accent,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

/// Tema do app: fundo neutro, cartões arredondados, vermelho como destaque
/// e botões em formato de pílula.
class AppTheme {
  static const radius = 16.0;

  static ThemeData light([Color accent = AppColors.accent]) =>
      _build(Brightness.light, AppPalette.light.copyWith(accent: accent));
  static ThemeData dark([Color accent = AppColors.accent]) =>
      _build(Brightness.dark, AppPalette.dark.copyWith(accent: accent));

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: brightness,
        ).copyWith(
          primary: p.accent,
          onPrimary: Colors.white,
          surface: p.surface,
          onSurface: p.text,
          // Botões "tonais" (ex.: lápis de editar) em cinza neutro.
          secondaryContainer: p.surface,
          onSecondaryContainer: p.text,
        );

    const pill = StadiumBorder();
    const buttonPadding = EdgeInsets.symmetric(horizontal: 28, vertical: 16);
    const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.background,
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: pill,
          padding: buttonPadding,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: pill,
          padding: buttonPadding,
          textStyle: buttonText,
          foregroundColor: p.text,
          side: BorderSide(color: p.border, width: 2),
          backgroundColor: p.surface,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.textMuted),
        prefixStyle: TextStyle(color: p.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: p.accent, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: p.surface,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }
}
