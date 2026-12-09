import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One place for the whole look of FiFund (taken from the Create Project
/// prototype). Change a colour here and the entire app follows.
class AppTheme {
  // ---------- palette ----------
  static const Color page = Color(0xFFE0E1FF); // lavender page background
  static const Color appBar = Color(0xFFF5F3FF);
  static const Color card = Color(0xFF595D87); // dark slate card
  static const Color field = Color(0xFFDFE0FF); // pill input fill
  static const Color green = Color(0xFF52C42B);
  static const Color greenDark = Color(0xFF2E7D1E);
  static const Color navy = Color(0xFF1A1B4B);
  static const Color hint = Color(0xFF8A8CB5);
  static const Color navBar = Color(0xFFE8E6FA);
  static const Color outline = Color(0xFFC5C7F0); // thin border on light things

  static const double pill = 28;

  static OutlineInputBorder _border(Color c, {double w = 0}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(pill),
        borderSide: w == 0
            ? BorderSide.none
            : BorderSide(color: c, width: w),
      );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: green,
      brightness: Brightness.light,
    ).copyWith(
      primary: green,
      onPrimary: Colors.white,
      secondary: card,
      surface: page,
      onSurface: navy,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: page,
      canvasColor: page,

      appBarTheme: const AppBarTheme(
        backgroundColor: card,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),

      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: navy,
            displayColor: navy,
          ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: hint),
        labelStyle: const TextStyle(color: navy, fontWeight: FontWeight.w600),
        floatingLabelStyle:
            const TextStyle(color: navy, fontWeight: FontWeight.w700),
        prefixIconColor: hint,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: _border(outline, w: 1.2),
        enabledBorder: _border(outline, w: 1.2),
        disabledBorder: _border(outline, w: 1.2),
        focusedBorder: _border(green, w: 2),
        errorBorder: _border(Colors.red.shade400, w: 1.5),
        focusedErrorBorder: _border(Colors.red.shade400, w: 2),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          disabledBackgroundColor: green.withValues(alpha: 0.5),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          shape: const StadiumBorder(),
          textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: card, width: 1.5),
          shape: const StadiumBorder(),
          textStyle:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: greenDark,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: green,
        disabledColor: field,
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide.none
              : const BorderSide(color: outline, width: 1.2),
        ),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(color: navy, fontWeight: FontWeight.w600),
        secondaryLabelStyle:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),

      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 3,
        shadowColor: navy.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: navy,
        textColor: navy,
      ),

      dividerTheme: DividerThemeData(
        color: navy.withValues(alpha: 0.1),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: green,
        linearTrackColor: field,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 8,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: appBar,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        titleTextStyle: const TextStyle(
            color: navy, fontSize: 20, fontWeight: FontWeight.w800),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: appBar,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : hint),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? green : field),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      tabBarTheme: const TabBarThemeData(
        labelColor: navy,
        unselectedLabelColor: hint,
        indicatorColor: green,
        labelStyle: TextStyle(fontWeight: FontWeight.w800),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBar,
        indicatorColor: Colors.white,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((s) {
          final sel = s.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
            color: sel ? greenDark : navy,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((s) {
          final sel = s.contains(WidgetState.selected);
          return IconThemeData(color: sel ? greenDark : navy);
        }),
      ),
    );
  }

  /// Dark slate rounded panel used for forms (login, create...).
  static BoxDecoration slatePanel = BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(32),
    boxShadow: [
      BoxShadow(
        color: navy.withValues(alpha: 0.18),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ],
  );
}
