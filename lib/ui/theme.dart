import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Cores da marca, tiradas do ícone do app (sino roxo com selo laranja).
class AppColors {
  static const violet = Color(0xFF6246EA);
  static const violetDeep = Color(0xFF4528C9);
  static const purple = Color(0xFF8B5CF6);
  static const orange = Color(0xFFFF9800);
  static const coral = Color(0xFFFF6B4A);
  static const teal = Color(0xFF10B39A);
  static const tealDeep = Color(0xFF0B8A7A);
  static const red = Color(0xFFE5484D);

  /// Fundo das telas: o roxo do cabeçalho, um pouco mais claro.
  static const background = Color(0xFF9A86F4);
  static const backgroundDark = Color(0xFF3A2C8A);

  /// Texto e ícones desenhados direto sobre o fundo roxo.
  static const onBackground = Colors.white;
  static const onBackgroundMuted = Color(0xE6FFFFFF);

  /// Gradiente principal (cabeçalhos, botão salvar, lembretes).
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [violet, purple],
  );

  /// Gradiente quente (destaques, "hoje", botão de adicionar).
  static const warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [orange, coral],
  );

  /// Gradiente da lista de compras.
  static const freshGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [teal, tealDeep],
  );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final cs =
      ColorScheme.fromSeed(
        seedColor: AppColors.violet,
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFFB4A5FF) : AppColors.violet,
        onPrimary: dark ? const Color(0xFF1E0F66) : Colors.white,
        secondary: AppColors.orange,
        onSecondary: Colors.white,
        tertiary: AppColors.teal,
        onTertiary: Colors.white,
        error: AppColors.red,
        surface: dark ? const Color(0xFF15131F) : const Color(0xFFF6F4FE),
        surfaceContainerLowest: dark ? const Color(0xFF1F1C2E) : Colors.white,
      );

  final radius = BorderRadius.circular(16);
  final base = ThemeData(colorScheme: cs, useMaterial3: true);
  final text = base.textTheme.apply(
    bodyColor: cs.onSurface,
    displayColor: cs.onSurface,
  );

  final bg = dark ? AppColors.backgroundDark : AppColors.background;

  return base.copyWith(
    scaffoldBackgroundColor: bg,
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: AppColors.onBackground,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: AppColors.onBackground,
        fontSize: 22,
      ),
    ),
    cardTheme: CardThemeData(
      color: cs.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: AppColors.violet.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: cs.primary,
        side: BorderSide(color: cs.primary.withValues(alpha: 0.4), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.orange,
      foregroundColor: Colors.white,
      elevation: 6,
      highlightElevation: 10,
      extendedTextStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 16,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: cs.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: cs.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: cs.primary, width: 2),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : cs.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? cs.primary
            : cs.surfaceContainerHighest,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.teal : null,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cs.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.teal,
      linearTrackColor: AppColors.teal.withValues(alpha: 0.15),
      linearMinHeight: 8,
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
  );
}

/// Botão grande com gradiente e sombra, para a ação principal da tela.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = AppColors.primaryGradient,
    this.height = 56,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final double height;

  @override
  Widget build(BuildContext context) {
    final shadow = gradient.colors.first;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: shadow.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: SizedBox(
            height: height,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) Icon(icon, color: Colors.white, size: 26),
                if (icon != null && label.isNotEmpty) const SizedBox(width: 10),
                if (label.isNotEmpty)
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      letterSpacing: 0.3,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícone dentro de um quadrado arredondado colorido.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, required this.color, this.size = 40});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(icon, color: color, size: size * 0.55),
  );
}
