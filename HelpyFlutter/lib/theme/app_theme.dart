import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light =>
      _build(brightness: Brightness.light, c: HelpyTokens.light);

  static ThemeData get dark =>
      _build(brightness: Brightness.dark, c: HelpyTokens.dark);

  static ThemeData _build({
    required Brightness brightness,
    required HelpyTokens c,
  }) {
    final isDark = brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
    );
    final scheme = (isDark ? ColorScheme.dark : ColorScheme.light)(
      primary: c.accent,
      onPrimary: c.onAccent,
      secondary: c.lime,
      onSecondary: c.onAccent,
      secondaryContainer: c.tint,
      onSecondaryContainer: c.ink,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.canvas,
      surfaceContainerHigh: c.surfaceElevated,
      surfaceContainerHighest: c.tint,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSoft,
      outline: c.border,
      outlineVariant: c.border,
      error: c.danger,
    );

    // Escala tipográfica de iOS llevada a Inter, que es algo más ancha.
    TextStyle type(
      double size,
      FontWeight weight,
      double spacing, {
      double? height,
      Color? color,
    }) => TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      letterSpacing: spacing,
      height: height,
      color: color ?? c.ink,
    );
    final text = TextTheme(
      displayLarge: type(48, FontWeight.w700, -1.8, height: 1.05),
      displayMedium: type(40, FontWeight.w700, -1.4, height: 1.06),
      displaySmall: type(34, FontWeight.w700, -1.1, height: 1.1),
      headlineLarge: type(31, FontWeight.w700, -0.9, height: 1.14),
      headlineMedium: type(25, FontWeight.w700, -0.6, height: 1.18),
      headlineSmall: type(19.5, FontWeight.w700, -0.45, height: 1.22),
      titleLarge: type(17, FontWeight.w600, -0.35, height: 1.28),
      titleMedium: type(16, FontWeight.w600, -0.28, height: 1.3),
      titleSmall: type(14.5, FontWeight.w600, -0.2, height: 1.32),
      bodyLarge: type(16, FontWeight.w400, -0.28, height: 1.36),
      bodyMedium: type(
        14.5,
        FontWeight.w400,
        -0.15,
        height: 1.4,
        color: c.inkSoft,
      ),
      bodySmall: type(
        13,
        FontWeight.w400,
        -0.08,
        height: 1.38,
        color: c.inkSoft,
      ),
      labelLarge: type(16, FontWeight.w600, -0.28),
      labelMedium: type(13, FontWeight.w500, -0.08, color: c.inkSoft),
      labelSmall: type(12, FontWeight.w500, 0, color: c.inkFaint),
    );

    final fieldBorder = _FieldBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide.none,
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

    return base.copyWith(
      extensions: [c],
      colorScheme: scheme,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.surfaceElevated,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.fat.withValues(alpha: 0.24),
        selectionHandleColor: c.accent,
      ),
      // iOS no dibuja ondas: el toque oscurece la superficie y se suelta.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: c.ink.withValues(alpha: isDark ? 0.10 : 0.06),
      hoverColor: c.ink.withValues(alpha: 0.04),
      textTheme: text,
      primaryTextTheme: text,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: c.accent,
        scaffoldBackgroundColor: c.canvas,
        barBackgroundColor: c.canvas.withValues(alpha: 0.82),
        textTheme: CupertinoTextThemeData(
          primaryColor: c.accent,
          textStyle: text.bodyLarge,
          actionTextStyle: text.labelLarge,
          navTitleTextStyle: text.titleLarge,
          navLargeTitleTextStyle: text.headlineLarge,
          pickerTextStyle: type(20, FontWeight.w500, -0.4),
          dateTimePickerTextStyle: type(20, FontWeight.w500, -0.4),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: c.ink,
        centerTitle: true,
        titleTextStyle: text.titleLarge,
        actionsPadding: const EdgeInsets.only(right: 6),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(CupertinoIcons.chevron_back, size: 24),
        closeButtonIconBuilder: (_) =>
            const Icon(CupertinoIcons.xmark, size: 20),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 0.7, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // El campo es un relleno sobre la tarjeta, no una caja con borde.
        fillColor: c.tint,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: c.accent, width: 1.6),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: c.danger, width: 1.2),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: c.danger, width: 1.6),
        ),
        labelStyle: text.bodyLarge?.copyWith(color: c.inkSoft),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: c.inkSoft),
        hintStyle: text.bodyLarge?.copyWith(color: c.inkFaint),
        prefixIconColor: c.inkSoft,
        suffixIconColor: c.inkSoft,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.tint,
          disabledForegroundColor: c.inkFaint,
          minimumSize: const Size.fromHeight(52),
          padding: buttonPadding,
          shape: const StadiumBorder(),
          elevation: 0,
          iconSize: 19,
          textStyle: text.labelLarge,
        ),
      ),
      // Botón secundario: relleno gris de iOS en lugar de contorno.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          backgroundColor: c.tint,
          disabledBackgroundColor: c.tint.withValues(alpha: 0.6),
          disabledForegroundColor: c.inkFaint,
          minimumSize: const Size.fromHeight(52),
          padding: buttonPadding,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          iconSize: 19,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          shape: const StadiumBorder(),
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size.square(44),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        elevation: 0,
        highlightElevation: 0,
        shape: const StadiumBorder(),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.accent,
        secondarySelectedColor: c.accent,
        checkmarkColor: c.onAccent,
        showCheckmark: false,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: text.titleSmall?.copyWith(
          fontWeight: FontWeight.w500,
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? c.onAccent : c.ink,
          ),
        ),
        secondaryLabelStyle: text.titleSmall?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? c.onAccent : c.ink,
          ),
        ),
      ),
      // Los SegmentedButton que queden se leen como el control de iOS.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.tint,
          foregroundColor: c.inkSoft,
          selectedBackgroundColor: isDark ? const Color(0xFF636366) : c.surface,
          selectedForegroundColor: c.ink,
          side: BorderSide(color: c.tint, width: 2),
          shape: AppRadius.shape(12),
          textStyle: text.titleSmall,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        // Con un icono transparente el botón mide igual encendido y apagado.
        thumbIcon: const WidgetStatePropertyAll(
          Icon(Icons.circle, color: Colors.transparent),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.steps
              : (isDark ? const Color(0xFF48484A) : const Color(0xFFD9D9DE)),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 5,
        activeTrackColor: c.accent,
        inactiveTrackColor: isDark
            ? const Color(0xFF48484A)
            : const Color(0xFFDCDCE1),
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
        thumbColor: Colors.white,
        overlayColor: Colors.transparent,
        thumbShape: const HelpySliderThumb(),
        trackShape: const RoundedRectSliderTrackShape(),
        valueIndicatorColor: c.accent,
        valueIndicatorTextStyle: text.titleSmall?.copyWith(color: c.onAccent),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const CircleBorder(),
        side: BorderSide(color: c.inkFaint, width: 1.5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.tint,
        circularTrackColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: ShapeDecoration(
          color: c.accent,
          shape: AppRadius.shape(AppRadius.sm),
        ),
        textStyle: text.labelMedium?.copyWith(color: c.onAccent),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? c.tint : c.ink,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        contentTextStyle: text.titleSmall?.copyWith(color: Colors.white),
        actionTextColor: Colors.white,
        shape: AppRadius.shape(18),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceElevated,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.32),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: isDark
            ? const Color(0xFF5A5A5E)
            : const Color(0xFFC9C9CE),
        dragHandleSize: const Size(36, 5),
        clipBehavior: Clip.antiAlias,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceElevated,
        barrierColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.32),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 18),
        contentTextStyle: text.bodyMedium,
        shape: AppRadius.shape(AppRadius.xl),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 14,
        shadowColor: Colors.black.withValues(alpha: 0.28),
        position: PopupMenuPosition.under,
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
        iconColor: c.inkSoft,
        shape: AppRadius.shape(18),
        labelTextStyle: WidgetStatePropertyAll(text.bodyLarge),
        textStyle: text.bodyLarge,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(textStyle: text.bodyLarge),
      listTileTheme: ListTileThemeData(
        iconColor: c.ink,
        textColor: c.ink,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 11,
        minTileHeight: 52,
        horizontalTitleGap: 14,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
        leadingAndTrailingTextStyle: text.bodyLarge?.copyWith(color: c.inkSoft),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.surfaceElevated,
        headerForegroundColor: c.ink,
        weekdayStyle: text.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        dayStyle: text.bodyLarge,
        todayBorder: BorderSide.none,
        dividerColor: c.border,
        shape: AppRadius.shape(AppRadius.xl),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.surfaceElevated,
        dialBackgroundColor: c.tint,
        hourMinuteColor: c.tint,
        shape: AppRadius.shape(AppRadius.xl),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.ink,
        unselectedLabelColor: c.inkSoft,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
        indicatorColor: c.accent,
        dividerColor: c.border,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

/// Desplazamiento de iOS en todas las plataformas: rebote y sin brillo.
class HelpyScrollBehavior extends MaterialScrollBehavior {
  const HelpyScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(
        decelerationRate: ScrollDecelerationRate.fast,
        parent: RangeMaintainingScrollPhysics(),
      );

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Botón blanco con sombra suave, como el control deslizante de iOS.
class HelpySliderThumb extends SliderComponentShape {
  const HelpySliderThumb();

  static const double radius = 13;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center + const Offset(0, 2),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
  }
}

/// Campo relleno con esquinas redondeadas. La etiqueta flota dentro del relleno
/// y no encima del borde, porque el campo no dibuja una caja.
class _FieldBorder extends OutlineInputBorder {
  const _FieldBorder({super.borderSide, super.borderRadius});

  @override
  bool get isOutline => false;

  @override
  _FieldBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => _FieldBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  _FieldBorder scale(double t) => _FieldBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is _FieldBorder
      ? _FieldBorder(
          borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
          borderRadius: BorderRadius.lerp(a.borderRadius, borderRadius, t)!,
        )
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is _FieldBorder
      ? _FieldBorder(
          borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
          borderRadius: BorderRadius.lerp(borderRadius, b.borderRadius, t)!,
        )
      : super.lerpTo(b, t);

  // Sin hueco para la etiqueta: el contorno del foco se dibuja completo.
  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection);
}
