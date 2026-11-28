import 'package:flutter/material.dart';
import 'taze_icons.dart';
import 'taze_motion.dart';

/// Astryx Matcha renk paleti (Meta Astryx tasarım sistemi, `@astryxdesign/theme-matcha`).
/// Sayılar Astryx basamaklarıdır: açık temada `neutral.light[20]`, koyu temada
/// `neutral.dark[75]` gibi. Ekranlar bu sınıfa değil, `ColorScheme`,
/// [TazeStatusColors] ve [StorageStyle] üzerinden renge ulaşır.
abstract final class AstryxMatcha {
  // Neutral (zeytin) — açık
  static const n20 = Color(0xff3e481d); // accent, metin
  static const n30 = Color(0xff5a6b2a); // ikincil metin
  static const n40 = Color(0xff707e46); // ikincil ikon
  static const n70 = Color(0xffb7c29e); // vurgulu kenarlık
  static const n75 = Color(0xffc0cba9); // pasif metin
  static const n80 = Color(0xffced7bc);
  static const n85 = Color(0xffdce3ce); // kenarlık
  static const n90 = Color(0xffe7ead4);
  static const n95 = Color(0xfff0f0e0); // gövde zemini
  // Neutral — koyu
  static const d5 = Color(0xff12140e); // gövde zemini
  static const d10 = Color(0xff1a1c14); // yüzey
  static const d15 = Color(0xff1e2016); // kart
  static const d30 = Color(0xff5a6440); // vurgulu kenarlık
  static const d60 = Color(0xff94a468); // ikincil ikon
  static const d70 = Color(0xffa8bf6a); // ikincil metin
  static const d75 = Color(0xffc0cba9); // accent, metin
}

/// Astryx aralık ölçeği (`--spacing-1` … `--spacing-8`, 4 px taban).
/// Ekranlarda serbest sayı yerine bunlar kullanılır.
abstract final class TazeSpace {
  static const xxs = 2.0; // spacing-0-5
  static const xs = 4.0; // spacing-1
  static const sm = 8.0; // spacing-2
  static const md = 12.0; // spacing-3
  static const lg = 16.0; // spacing-4
  static const xl = 24.0; // spacing-6
  static const xxl = 32.0; // spacing-8

  /// Ekran kenarı boşluğu (spacing-5).
  static const page = 20.0;
}

/// Astryx Matcha köşe yarıçapları.
abstract final class TazeRadius {
  /// `--radius-inner`: rozet, küçük iç öğe.
  static const sm = 6.0;

  /// `--radius-element`: alan, liste satırı, ikon karosu.
  static const md = 12.0;

  /// `--radius-container`: kart, özet yüzeyi.
  static const lg = 18.0;

  /// `--radius-chat`: alt sayfa ve diyalog.
  static const xl = 28.0;

  /// `--radius-full`: Matcha'da düğmeler ve çipler hap biçimlidir.
  static const full = 999.0;
}

/// Astryx `--shadow-low`: yalnızca seçili segment gibi yükseltilmiş küçük yüzeyler.
abstract final class TazeShadow {
  static List<BoxShadow> low(BuildContext context, {double opacity = 1}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? Colors.black : AstryxMatcha.n20;
    return [
      BoxShadow(
        color: base.withValues(alpha: (dark ? .25 : .05) * opacity),
        offset: const Offset(0, 2),
        blurRadius: 4,
      ),
      BoxShadow(
        color: base.withValues(alpha: (dark ? .40 : .10) * opacity),
        offset: const Offset(0, 4),
        blurRadius: 8,
      ),
    ];
  }
}

/// Uyarı renkleri depolama renklerinden bağımsızdır ve hep metin/ikonla birlikte
/// kullanılır; renk tek başına anlam taşımaz. Değerler Astryx Matcha
/// `--color-text-warning`, `--color-warning-muted`, `--color-text-error`,
/// `--color-error-muted` ve `--color-on-*-muted` token'larından gelir.
@immutable
class TazeStatusColors extends ThemeExtension<TazeStatusColors> {
  const TazeStatusColors({
    required this.caution,
    required this.onCautionContainer,
    required this.cautionContainer,
    required this.danger,
    required this.dangerContainer,
    required this.onDangerContainer,
    required this.card,
    required this.track,
  });
  final Color caution, cautionContainer, onCautionContainer;
  final Color danger, dangerContainer, onDangerContainer;

  /// Liste kartları ve özet yüzeyi (`--color-background-card`).
  final Color card;

  /// Bölümlü seçici zemini (depolama sekmeleri).
  final Color track;

  static const light = TazeStatusColors(
    caution: Color(0xff836700),
    cautionContainer: Color(0xfffdf3d0),
    onCautionContainer: Color(0xff755b00),
    danger: Color(0xffcc0000),
    dangerContainer: Color(0xffffdfdf),
    onDangerContainer: Color(0xffb10000),
    card: Colors.white,
    track: AstryxMatcha.n90,
  );
  static const dark = TazeStatusColors(
    caution: Color(0xffffe08b),
    cautionContainer: Color(0xff393620),
    onCautionContainer: Color(0xffffe08b),
    danger: Color(0xffff7a7a),
    dangerContainer: Color(0xff3a281f),
    onDangerContainer: Color(0xffff7a7a),
    card: AstryxMatcha.d15,
    track: AstryxMatcha.d10,
  );

  static TazeStatusColors of(BuildContext context) =>
      Theme.of(context).extension<TazeStatusColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  TazeStatusColors copyWith() => this;

  @override
  TazeStatusColors lerp(TazeStatusColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return TazeStatusColors(
      caution: mix(caution, other.caution),
      cautionContainer: mix(cautionContainer, other.cautionContainer),
      onCautionContainer: mix(onCautionContainer, other.onCautionContainer),
      danger: mix(danger, other.danger),
      dangerContainer: mix(dangerContainer, other.dangerContainer),
      onDangerContainer: mix(onDangerContainer, other.onDangerContainer),
      card: mix(card, other.card),
      track: mix(track, other.track),
    );
  }
}

abstract final class TazeTheme {
  /// Marka rengi: Astryx Matcha accent (`neutral.light[20]`).
  static const green = AstryxMatcha.n20;

  /// Astryx Matcha gövde fontu. Uygulamayla birlikte gelir (OFL), ağ gerekmez.
  static const font = 'DM Sans';

  static ColorScheme _scheme(Brightness brightness, TazeStatusColors status) {
    if (brightness == Brightness.dark) {
      return ColorScheme(
        brightness: brightness,
        primary: AstryxMatcha.d75,
        onPrimary: AstryxMatcha.n20,
        primaryContainer: const Color(0xff323528),
        onPrimaryContainer: AstryxMatcha.d75,
        secondary: AstryxMatcha.d70,
        onSecondary: AstryxMatcha.n20,
        secondaryContainer: const Color(0xff323528),
        onSecondaryContainer: AstryxMatcha.d75,
        tertiary: const Color(0xff6ccaaa),
        onTertiary: AstryxMatcha.d5,
        error: status.danger,
        onError: AstryxMatcha.d5,
        errorContainer: status.dangerContainer,
        onErrorContainer: status.onDangerContainer,
        surface: AstryxMatcha.d5,
        onSurface: AstryxMatcha.d75,
        onSurfaceVariant: AstryxMatcha.d70,
        surfaceContainerLowest: AstryxMatcha.d5,
        surfaceContainerLow: AstryxMatcha.d10,
        surfaceContainer: AstryxMatcha.d15,
        surfaceContainerHigh: const Color(0xff26291d),
        surfaceContainerHighest: const Color(0xff2f3125),
        outline: AstryxMatcha.d30,
        outlineVariant: const Color(0xff2f3125),
        inverseSurface: AstryxMatcha.d75,
        onInverseSurface: AstryxMatcha.n20,
        inversePrimary: AstryxMatcha.n20,
        shadow: Colors.black,
        scrim: const Color(0xcc3e481d),
      );
    }
    return ColorScheme(
      brightness: brightness,
      primary: AstryxMatcha.n20,
      onPrimary: Colors.white,
      primaryContainer: AstryxMatcha.n90,
      onPrimaryContainer: AstryxMatcha.n20,
      secondary: AstryxMatcha.n30,
      onSecondary: Colors.white,
      secondaryContainer: AstryxMatcha.n90,
      onSecondaryContainer: AstryxMatcha.n20,
      tertiary: const Color(0xff2e6b5a),
      onTertiary: Colors.white,
      error: status.danger,
      onError: Colors.white,
      errorContainer: status.dangerContainer,
      onErrorContainer: status.onDangerContainer,
      surface: AstryxMatcha.n95,
      onSurface: AstryxMatcha.n20,
      onSurfaceVariant: AstryxMatcha.n30,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xfff7f7ec),
      surfaceContainer: AstryxMatcha.n90,
      surfaceContainerHigh: AstryxMatcha.n85,
      surfaceContainerHighest: AstryxMatcha.n80,
      outline: AstryxMatcha.n70,
      outlineVariant: AstryxMatcha.n85,
      inverseSurface: AstryxMatcha.n20,
      onInverseSurface: AstryxMatcha.n95,
      inversePrimary: AstryxMatcha.d75,
      shadow: AstryxMatcha.n20,
      scrim: const Color(0x803e481d),
    );
  }

  static ThemeData create(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final status = dark ? TazeStatusColors.dark : TazeStatusColors.light;
    final scheme = _scheme(brightness, status);
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: font,
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final outline = scheme.outlineVariant;
    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(TazeRadius.md),
      borderSide: BorderSide(color: scheme.outline),
    );
    const pill = StadiumBorder();
    const buttonText = TextStyle(
      fontFamily: font,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      extensions: [status],
      // Astryx yazı ölçeği (base 16): 30 / 26 / 22 / 19 / 16 / 14 / 12.
      // 12'nin altı kullanılmaz.
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: -.5,
        ),
        headlineMedium: text.headlineMedium?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          height: 1.25,
          letterSpacing: -.4,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          height: 1.3,
          letterSpacing: -.2,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          height: 1.3,
          letterSpacing: -.1,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        titleSmall: text.titleSmall?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
        bodySmall: text.bodySmall?.copyWith(
          fontSize: 13,
          height: 1.4,
          color: scheme.onSurfaceVariant,
        ),
        labelLarge: text.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: text.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: text.labelSmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: font,
          color: scheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -.1,
        ),
      ),
      cardTheme: CardThemeData(
        color: status.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.lg),
          side: BorderSide(color: outline),
        ),
      ),
      dividerTheme: DividerThemeData(color: outline, space: 1, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: status.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: TazeSpace.lg,
          vertical: TazeSpace.md + TazeSpace.xxs,
        ),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: field,
        enabledBorder: field,
        disabledBorder: field.copyWith(borderSide: BorderSide(color: outline)),
        focusedBorder: field.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: field.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: field.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: TazeSpace.xl),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: status.card,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: TazeSpace.xl),
          shape: pill,
          side: BorderSide(color: scheme.outline),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: TazeSpace.lg),
          shape: pill,
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: scheme.onSurface,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        shape: pill,
        extendedTextStyle: buttonText,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: status.card,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide(color: scheme.outline),
        shape: pill,
        labelStyle: TextStyle(
          fontFamily: font,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: TazeSpace.xs),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.sm),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? scheme.primary : status.track,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.outline,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: status.track,
        circularTrackColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.md),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: status.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: scheme.secondaryContainer,
        indicatorShape: pill,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: font,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      // Aynı sakin geçiş her platformda; azaltılmış hareket açıksa anında.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: TazePageTransitionsBuilder(),
          // iOS'ta kenardan kaydırarak geri dönme hareketi korunur.
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: TazePageTransitionsBuilder(),
          TargetPlatform.linux: TazePageTransitionsBuilder(),
          TargetPlatform.macOS: TazePageTransitionsBuilder(),
          TargetPlatform.windows: TazePageTransitionsBuilder(),
        },
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TazeRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: status.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.xl),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: status.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.md),
          side: BorderSide(color: outline),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 14,
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.onInverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.md),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(TazeRadius.sm),
        ),
        textStyle: TextStyle(
          fontFamily: font,
          fontSize: 12,
          color: scheme.onInverseSurface,
        ),
      ),
    );
  }
}

/// Depolama alanı renkleri Astryx kategorik renklerinden gelir:
/// Tümü = gray, Buzdolabı = teal, Kiler = orange, Dondurucu = blue.
/// Ön plan `--color-text-<renk>`, zemin `--color-background-<renk>` (%20)
/// karttaki görünür sonucudur.
class StorageStyle {
  const StorageStyle(
    this.name,
    this.icon,
    this.accent,
    this.tint, {
    required this.darkAccent,
    required this.darkTint,
  });
  final String name;
  final TazeIcon icon;
  final Color accent, tint, darkAccent, darkTint;
  static const all = StorageStyle(
    'Tümü',
    TazeIcon.all,
    AstryxMatcha.n20,
    Color(0xffe2e5da),
    darkAccent: AstryxMatcha.d75,
    darkTint: Color(0xff2a2e1e),
  );
  static const fridge = StorageStyle(
    'Buzdolabı',
    TazeIcon.fridge,
    Color(0xff245546),
    Color(0xffd5e1de),
    darkAccent: Color(0xff6ccaaa),
    darkTint: Color(0xff2a3e30),
  );
  static const pantry = StorageStyle(
    'Kiler',
    TazeIcon.pantry,
    Color(0xff6a5031),
    Color(0xfff3e4d2),
    darkAccent: Color(0xffe0a04a),
    darkTint: Color(0xff42361d),
  );
  static const freezer = StorageStyle(
    'Dondurucu',
    TazeIcon.freezer,
    Color(0xff2e4a6e),
    Color(0xffd8dfe8),
    darkAccent: Color(0xff8dbce0),
    darkTint: Color(0xff2b3542),
  );
  static const values = [all, fridge, pantry, freezer];
  static StorageStyle of(String name) =>
      values.firstWhere((s) => s.name == name, orElse: () => all);
  Color foreground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkAccent : accent;
  Color background(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTint : tint;
}

const _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];
const _weekdays = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

/// "16 Kasım, Pazartesi"
String longDay(DateTime d) =>
    '${d.day} ${_months[d.month - 1]}, ${_weekdays[d.weekday - 1]}';

/// "16 Kas"
String shortDay(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)}';
