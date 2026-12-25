import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

/// Botón circular de barra (44 pt de toque, 38 pt visibles).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.prominent = false,
    this.color,
    this.size = 38,
    this.iconSize = 19,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Relleno grafito para la acción principal de la barra.
  final bool prominent;
  final Color? color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: TactileTap(
          enabled: enabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: SizedBox.square(
              dimension: math.max(44, size),
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: prominent ? c.accent : (color ?? c.surface),
                  ),
                  child: SizedBox.square(
                    dimension: size,
                    child: Icon(
                      icon,
                      size: iconSize,
                      color: !enabled
                          ? c.inkFaint
                          : (prominent ? c.onAccent : c.ink),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de tres zonas con el centro siempre en el eje de la pantalla,
/// midan lo que midan los lados.
class HelpyTopBar extends StatelessWidget {
  const HelpyTopBar({super.key, this.leading, this.center, this.trailing});

  static const double height = 52;

  final Widget? leading;
  final Widget? center;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: NavigationToolbar(
      leading: leading == null
          ? null
          : Align(
              widthFactor: 1,
              alignment: Alignment.centerLeft,
              child: leading,
            ),
      middle: center,
      trailing: trailing,
      middleSpacing: 8,
    ),
  );
}

/// Página raíz al estilo iOS: barra translúcida, título grande que se pliega,
/// arrastrar para actualizar y espacio para la barra de pestañas flotante.
class HelpyScrollPage extends StatefulWidget {
  const HelpyScrollPage({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.center,
    this.trailing,
    this.onRefresh,
    this.controller,
    this.maxWidth = kMaxContentWidth,
    required this.children,
  });

  /// Título grande. Al desplazar pasa al centro de la barra si [center] es
  /// nulo.
  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? center;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;
  final double maxWidth;
  final List<Widget> children;

  @override
  State<HelpyScrollPage> createState() => _HelpyScrollPageState();
}

class _HelpyScrollPageState extends State<HelpyScrollPage> {
  final _offset = ValueNotifier<double>(0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _offset.value = n.metrics.pixels;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final insets = MediaQuery.paddingOf(context);
    final hasBar =
        widget.leading != null ||
        widget.center != null ||
        widget.trailing != null ||
        widget.title != null;
    final barHeight = hasBar ? HelpyTopBar.height : 0.0;
    final top = insets.top + barHeight;
    final title = widget.title;
    final subtitle = widget.subtitle;
    final collapsed = title == null
        ? null
        : ValueListenableBuilder<double>(
            valueListenable: _offset,
            builder: (_, offset, child) => AnimatedOpacity(
              opacity: offset > 34 ? 1 : 0,
              duration: HelpyMotion.quick,
              child: child,
            ),
            child: ExcludeSemantics(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge,
              ),
            ),
          );

    return RevealGroup(
      child: Align(
        alignment: Alignment.topCenter,
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                controller: widget.controller,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Reserva el alto de la barra: al revelar un elemento con
                  // teclado o lector de pantalla no queda escondido debajo.
                  PinnedHeaderSliver(child: SizedBox(height: top)),
                  if (widget.onRefresh case final refresh?)
                    CupertinoSliverRefreshControl(
                      onRefresh: refresh,
                      refreshTriggerPullDistance: 96,
                      refreshIndicatorExtent: 54,
                      builder: (_, mode, pulled, trigger, _) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            top: pulled / 2 - 12,
                            child: Opacity(
                              opacity: (pulled / 44).clamp(0.0, 1.0),
                              child: mode == RefreshIndicatorMode.drag
                                  ? CupertinoActivityIndicator.partiallyRevealed(
                                      radius: 12,
                                      progress: (pulled / trigger).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                    )
                                  : const CupertinoActivityIndicator(
                                      radius: 12,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      4,
                      AppSpacing.page,
                      insets.bottom + 28,
                    ),
                    sliver: SliverList.list(
                      children: [
                        for (final child in [
                          if (title != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 2, 4, 14),
                              child: _LargeTitle(title, subtitle),
                            ),
                          ...widget.children,
                        ])
                          Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: widget.maxWidth,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: child,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (hasBar)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: ValueListenableBuilder<double>(
                  valueListenable: _offset,
                  builder: (_, offset, bar) => _BarMaterial(
                    strength: (offset / 18).clamp(0.0, 1.0),
                    color: c.canvas,
                    line: c.border,
                    child: bar!,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      insets.top,
                      AppSpacing.page,
                      0,
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: widget.maxWidth),
                        child: HelpyTopBar(
                          leading: widget.leading,
                          center: widget.center ?? collapsed,
                          trailing: widget.trailing,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LargeTitle extends StatelessWidget {
  const _LargeTitle(this.title, this.subtitle);

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: LetterReveal(title, style: text.headlineLarge),
        ),
        if (subtitle case final value?) ...[
          const SizedBox(height: 2),
          LetterReveal(
            value,
            style: text.bodyMedium,
            delay: const Duration(milliseconds: 90),
          ),
        ],
      ],
    );
  }
}

/// Material translúcido de barra. Con fuerza 0 no crea ninguna capa.
class _BarMaterial extends StatelessWidget {
  const _BarMaterial({
    required this.strength,
    required this.color,
    required this.line,
    required this.child,
  });

  final double strength;
  final Color color;
  final Color line;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (strength <= 0) return child;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20 * strength, sigmaY: 20 * strength),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.84 * strength),
            border: Border(
              bottom: BorderSide(
                color: line.withValues(alpha: line.a * strength),
                width: 0.5,
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

typedef HelpyTab = ({IconData icon, IconData selectedIcon, String label});

/// Barra de pestañas flotante de iOS: cápsula translúcida, indicador que se
/// desliza y la acción de añadir separada a la derecha.
class HelpyTabBar extends StatelessWidget {
  const HelpyTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelected,
    required this.onAdd,
    required this.addTooltip,
  });

  static const double height = 62;

  final List<HelpyTab> tabs;
  final int index;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;
  final String addTooltip;

  /// Separación inferior: respeta el gesto de inicio y los tres botones.
  static double bottomGap(double inset) =>
      inset > 36 ? inset + 6 : math.max(inset - 4, 12);

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gap = bottomGap(MediaQuery.paddingOf(context).bottom);
    final glass = isDark
        ? const Color(0xFF2C2C2E).withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.82);
    final rim = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.9);
    final shadow = [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.13),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];

    return DecoratedBox(
      // Funde el contenido que pasa por debajo, como el borde de iOS 26.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            c.canvas.withValues(alpha: 0),
            c.canvas.withValues(alpha: 0.86),
          ],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, gap),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Row(
              children: [
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(height / 2),
                      boxShadow: shadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(height / 2),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: glass,
                            borderRadius: BorderRadius.circular(height / 2),
                            border: Border.all(color: rim, width: 0.8),
                          ),
                          child: SizedBox(
                            height: height,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: _tabs(context, c, isDark),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: addTooltip,
                  child: Semantics(
                    button: true,
                    child: TactileTap(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          onAdd();
                        },
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.accent,
                            boxShadow: shadow,
                          ),
                          child: SizedBox.square(
                            dimension: height,
                            child: Icon(
                              CupertinoIcons.add,
                              size: 26,
                              color: c.onAccent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs(BuildContext context, HelpyTokens c, bool isDark) => Stack(
    children: [
      AnimatedAlign(
        alignment: Alignment(
          tabs.length < 2 ? 0 : -1 + 2 * index / (tabs.length - 1),
          0,
        ),
        duration: HelpyMotion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 360),
        curve: HelpyMotion.sheet,
        child: FractionallySizedBox(
          widthFactor: 1 / tabs.length,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.ink.withValues(alpha: isDark ? 0.14 : 0.07),
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        ),
      ),
      Row(
        children: [
          for (final (i, tab) in tabs.indexed)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (i != index) HapticFeedback.selectionClick();
                    onSelected(i);
                  },
                  child: _TabItem(tab: tab, selected: i == index),
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.selected});

  final HelpyTab tab;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final color = selected ? c.ink : c.inkSoft;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedSwitcher(
          duration: HelpyMotion.quick,
          child: Icon(
            selected ? tab.selectedIcon : tab.icon,
            key: ValueKey(selected),
            size: 23,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        // Como en iOS, la etiqueta apenas crece: el ancho no da para más.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              tab.label,
              maxLines: 1,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.2),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                letterSpacing: -0.1,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Control segmentado deslizante de iOS.
class HelpySegmented<T extends Object> extends StatelessWidget {
  const HelpySegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = Theme.of(context).textTheme.titleSmall!;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Todas las opciones comparten tamaño: el que cabe en la más larga.
        final room = (constraints.maxWidth - 6) / options.length - 16;
        final factor = (room / _widestLabel(context, style)).clamp(0.5, 1.0);
        return SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<T>(
            groupValue: value,
            backgroundColor: isDark
                ? const Color(0xFF2C2C2E)
                : const Color(0xFFE4E4EA),
            thumbColor: isDark ? const Color(0xFF636366) : Colors.white,
            padding: const EdgeInsets.all(3),
            onValueChanged: (next) {
              if (next == null || next == value) return;
              HapticFeedback.selectionClick();
              onChanged(next);
            },
            children: {
              for (final MapEntry(:key, value: label) in options.entries)
                key: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: style.copyWith(
                        fontSize: style.fontSize! * factor,
                        color: key == value ? c.ink : c.inkSoft,
                      ),
                    ),
                  ),
                ),
            },
          ),
        );
      },
    );
  }

  double _widestLabel(BuildContext context, TextStyle style) {
    var widest = 1.0;
    for (final label in options.values) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return widest;
  }
}

/// Cuadro de color con símbolo blanco, como en Ajustes de iOS.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: AppRadius.shape(8)),
    child: SizedBox.square(
      dimension: 30,
      child: Icon(icon, size: 18, color: Colors.white),
    ),
  );
}

/// Fila de lista agrupada: icono, título, valor a la derecha y flecha.
class HelpyRow extends StatelessWidget {
  const HelpyRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.trailing,
    this.onTap,
    this.chevron,
    this.titleColor,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Por defecto aparece cuando la fila se puede tocar y no lleva [trailing].
  final bool? chevron;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final showChevron = chevron ?? (onTap != null && trailing == null);
    // Con letra grande el valor baja a una segunda línea.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 21;
    final valueText = value == null
        ? null
        : Text(
            value!,
            maxLines: stacked ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            textAlign: stacked ? TextAlign.start : TextAlign.end,
            style: text.bodyLarge?.copyWith(
              color: c.inkSoft,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.bodyLarge?.copyWith(color: titleColor),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(subtitle!, style: text.bodySmall),
                      ],
                      if (stacked && valueText != null) valueText,
                    ],
                  ),
                ),
                if (!stacked && valueText != null) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.min(
                        MediaQuery.sizeOf(context).width / 2,
                        280,
                      ),
                    ),
                    child: valueText,
                  ),
                ],
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
                if (showChevron) ...[
                  const SizedBox(width: 6),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: c.inkFaint.withValues(alpha: 0.65),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fila con interruptor.
class HelpySwitchRow extends StatelessWidget {
  const HelpySwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: HelpyRow(
      title: title,
      subtitle: subtitle,
      leading: leading,
      chevron: false,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      trailing: CupertinoSwitch(
        value: value,
        activeTrackColor: HelpyTokens.of(context).steps,
        onChanged: onChanged,
      ),
    ),
  );
}

/// Cápsula − / + de iOS.
class HelpyStepper extends StatelessWidget {
  const HelpyStepper({
    super.key,
    required this.onMinus,
    required this.onPlus,
    this.minusTooltip = 'Disminuir',
    this.plusTooltip = 'Aumentar',
  });

  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final String minusTooltip;
  final String plusTooltip;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    Widget side(IconData icon, String tooltip, VoidCallback? onTap) => Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap();
              },
        child: SizedBox(
          width: 48,
          height: 40,
          child: Icon(icon, size: 18, color: onTap == null ? c.border : c.ink),
        ),
      ),
    );
    return Material(
      color: c.tint,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          side(CupertinoIcons.minus, minusTooltip, onMinus),
          SizedBox(width: 1, height: 18, child: ColoredBox(color: c.border)),
          side(CupertinoIcons.plus, plusTooltip, onPlus),
        ],
      ),
    );
  }
}

/// Texto de botón en una línea: se encoge antes que partir una palabra.
class FitLabel extends StatelessWidget {
  const FitLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1));
}

/// Cabecera de hoja: título centrado y botón de cierre circular.
class SheetHeader extends StatelessWidget {
  const SheetHeader(this.title, {super.key, this.subtitle, this.onClose});

  final String title;
  final String? subtitle;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: LetterReveal(
                      title,
                      style: text.headlineSmall?.copyWith(fontSize: 21),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: text.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: CupertinoIcons.xmark,
            tooltip: 'Cerrar',
            size: 32,
            iconSize: 15,
            color: c.tint,
            onPressed: onClose ?? () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
  }
}

/// Hoja inferior de iOS con cabecera, márgenes y teclado resueltos.
Future<T?> showHelpySheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 640),
  sheetAnimationStyle: const AnimationStyle(
    duration: Duration(milliseconds: 420),
    reverseDuration: Duration(milliseconds: 260),
    curve: HelpyMotion.sheet,
    reverseCurve: Curves.easeOutCubic,
  ),
  builder: (sheet) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      20 +
          MediaQuery.paddingOf(sheet).bottom +
          MediaQuery.viewInsetsOf(sheet).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(title, subtitle: subtitle),
        Builder(builder: builder),
      ],
    ),
  ),
);

/// Elección única en una hoja, con marca en la opción actual.
Future<T?> showHelpyOptions<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
  T? selected,
  Map<T, String> details = const {},
}) => showHelpySheet<T>(
  context,
  title: title,
  builder: (sheet) {
    final c = HelpyTokens.of(sheet);
    return GroupedSurface(
      color: c.tint,
      children: [
        for (final MapEntry(:key, value: label) in options.entries)
          HelpyRow(
            title: label,
            subtitle: details[key],
            chevron: false,
            trailing: key == selected
                ? Icon(CupertinoIcons.checkmark_alt, size: 22, color: c.ink)
                : const SizedBox(width: 22),
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.pop(sheet, key);
            },
          ),
      ],
    );
  },
);

/// Calendario en hoja. Devuelve la fecha tocada.
Future<DateTime?> showHelpyDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String title = 'Elegir fecha',
}) => showHelpySheet<DateTime>(
  context,
  title: title,
  builder: (sheet) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: CalendarDatePicker(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      onDateChanged: (date) {
        HapticFeedback.selectionClick();
        Navigator.pop(sheet, date);
      },
    ),
  ),
);

/// Rueda de hora de iOS en hoja.
Future<TimeOfDay?> showHelpyTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  String title = 'Elegir hora',
}) {
  var picked = initialTime;
  return showHelpySheet<TimeOfDay>(
    context,
    title: title,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 200,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            initialDateTime: DateTime(
              2024,
              1,
              1,
              initialTime.hour,
              initialTime.minute,
            ),
            onDateTimeChanged: (d) => picked = TimeOfDay.fromDateTime(d),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(sheet, picked),
          child: const Text('Listo'),
        ),
      ],
    ),
  );
}

/// Estado vacío o de error: símbolo, título, explicación y una acción.
class HelpyEmptyState extends StatelessWidget {
  const HelpyEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34, color: c.inkFaint),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: text.titleLarge),
          const SizedBox(height: 3),
          Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rueda de números de iOS en hoja. Con [decimal] añade la rueda de décimas.
Future<double?> showHelpyNumberPicker(
  BuildContext context, {
  required String title,
  String? subtitle,
  required double value,
  required int min,
  required int max,
  int step = 1,
  bool decimal = false,
  required String unit,
  String confirmLabel = 'Guardar',
}) {
  final start = value.clamp(min, max).toDouble();
  return showHelpySheet<double>(
    context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) {
      var picked = start;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HelpyNumberWheel(
            value: start,
            min: min,
            max: max,
            step: step,
            decimal: decimal,
            unit: unit,
            onChanged: (v) => picked = v,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(sheet, picked),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
}

/// Rueda de números suelta, para usar dentro de una hoja con más controles.
class HelpyNumberWheel extends StatefulWidget {
  const HelpyNumberWheel({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.onChanged,
    this.step = 1,
    this.decimal = false,
    this.height = 190,
  });

  final double value;
  final int min;
  final int max;
  final int step;
  final bool decimal;
  final String unit;
  final double height;
  final ValueChanged<double> onChanged;

  @override
  State<HelpyNumberWheel> createState() => _HelpyNumberWheelState();
}

class _HelpyNumberWheelState extends State<HelpyNumberWheel> {
  static const _extent = 42.0;
  late int _tenths = (widget.value * 10).round();
  late int _whole = widget.decimal
      ? _tenths ~/ 10
      : ((widget.value - widget.min) / widget.step).round() * widget.step +
            widget.min;
  late int _tenth = widget.decimal ? _tenths % 10 : 0;
  late final _wholeWheel = FixedExtentScrollController(
    initialItem: (_whole - widget.min) ~/ widget.step,
  );
  late final _tenthWheel = FixedExtentScrollController(initialItem: _tenth);

  @override
  void dispose() {
    _wholeWheel.dispose();
    _tenthWheel.dispose();
    super.dispose();
  }

  void _emit() {
    _tenths = _whole * 10 + _tenth;
    widget.onChanged((_tenths / 10).clamp(widget.min, widget.max).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget wheel({
      required FixedExtentScrollController controller,
      required int count,
      required String Function(int) label,
      required ValueChanged<int> onChanged,
      required double width,
      required Alignment align,
    }) => SizedBox(
      width: width,
      child: CupertinoPicker.builder(
        scrollController: controller,
        itemExtent: _extent,
        squeeze: 1.1,
        diameterRatio: 1.5,
        backgroundColor: Colors.transparent,
        selectionOverlay: null,
        childCount: count,
        onSelectedItemChanged: (i) {
          onChanged(i);
          _emit();
        },
        itemBuilder: (_, i) => Align(
          alignment: align,
          child: Text(label(i), maxLines: 1, style: style),
        ),
      ),
    );

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: SizedBox(
        height: widget.height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: _extent,
              decoration: ShapeDecoration(
                color: c.tint,
                shape: AppRadius.shape(12),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                wheel(
                  controller: _wholeWheel,
                  count: (widget.max - widget.min) ~/ widget.step + 1,
                  label: (i) => '${widget.min + i * widget.step}',
                  onChanged: (i) => _whole = widget.min + i * widget.step,
                  width: 92,
                  align: Alignment.centerRight,
                ),
                if (widget.decimal) ...[
                  Text(',', style: style),
                  wheel(
                    controller: _tenthWheel,
                    count: 10,
                    label: (i) => '$i',
                    onChanged: (i) => _tenth = i,
                    width: 26,
                    align: Alignment.centerLeft,
                  ),
                ],
                const SizedBox(width: 8),
                Text(
                  widget.unit,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: c.inkSoft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Rueda de fecha de iOS en hoja, para fechas lejanas como un nacimiento.
Future<DateTime?> showHelpyDateWheel(
  BuildContext context, {
  required String title,
  String? subtitle,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  var picked = initialDate;
  return showHelpySheet<DateTime>(
    context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 200,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.date,
            initialDateTime: initialDate,
            minimumDate: firstDate,
            maximumDate: lastDate,
            onDateTimeChanged: (d) => picked = d,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(sheet, picked),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}
