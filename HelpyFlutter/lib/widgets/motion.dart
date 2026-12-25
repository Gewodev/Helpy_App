import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Curvas y duraciones compartidas. No inventes valores en las pantallas.
abstract final class HelpyMotion {
  static const press = Duration(milliseconds: 130);
  static const quick = Duration(milliseconds: 200);
  static const standard = Duration(milliseconds: 280);
  static const data = Duration(milliseconds: 900);

  static const easeOut = Cubic(0.23, 1, 0.32, 1);
  static const easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// Curva de las hojas de iOS.
  static const sheet = Cubic(0.32, 0.72, 0, 1);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], o cero si la persona pidió reducir el movimiento.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}

/// Reproduce una sola vez la entrada de los [Reveal] que contiene.
///
/// Los hijos que aparecen después, por ejemplo al desplazar una lista, ya se
/// muestran en su sitio: la entrada no se repite.
class RevealGroup extends StatefulWidget {
  const RevealGroup({super.key, required this.child});

  final Widget child;

  static Animation<double>? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RevealScope>()?.animation;

  @override
  State<RevealGroup> createState() => _RevealGroupState();
}

class _RevealGroupState extends State<RevealGroup>
    with SingleTickerProviderStateMixin {
  static const total = Duration(milliseconds: 900);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: total,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (HelpyMotion.reduced(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _controller.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _RevealScope(animation: _controller, child: widget.child);
}

class _RevealScope extends InheritedWidget {
  const _RevealScope({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_RevealScope old) => old.animation != animation;
}

/// Aparición con un leve ascenso, escalonada según [order] dentro del
/// [RevealGroup] más cercano. Sin grupo, muestra el hijo tal cual.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = RevealGroup._of(context);
    if (animation == null) return child;
    final start = math.min(order, 9) * 0.05;
    final curve = CurveTween(
      curve: Interval(start, start + 0.5, curve: HelpyMotion.easeOut),
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (_, child) {
        final t = curve.evaluate(animation);
        return Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: child,
        );
      },
      child: FadeTransition(opacity: animation.drive(curve), child: child),
    );
  }
}

/// Texto que entra letra por letra la primera vez y cuando cambia.
///
/// Debajo hay un [Text] normal: conserva el tamaño, el interletraje, el lector
/// de pantalla y las búsquedas por texto. Solo se anima el dibujo.
class LetterReveal extends StatefulWidget {
  const LetterReveal(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.delay = Duration.zero,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final Duration delay;

  @override
  State<LetterReveal> createState() => _LetterRevealState();
}

class _LetterRevealState extends State<LetterReveal>
    with SingleTickerProviderStateMixin {
  static const _letter = 320;
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;

  int get _delayMs => widget.delay.inMilliseconds;
  int get _spreadMs => math.min(widget.text.length * 24, 420);

  void _play() {
    _controller.duration = Duration(
      milliseconds: _delayMs + _spreadMs + _letter,
    );
    _controller.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (HelpyMotion.reduced(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _play();
    }
    _started = true;
  }

  @override
  void didUpdateWidget(covariant LetterReveal old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text && !HelpyMotion.reduced(context)) _play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _LetterRevealPaint(
    animation: _controller,
    delay: _delayMs.toDouble(),
    spread: _spreadMs.toDouble(),
    letter: _letter.toDouble(),
    child: Text(
      widget.text,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    ),
  );
}

class _LetterRevealPaint extends SingleChildRenderObjectWidget {
  const _LetterRevealPaint({
    required this.animation,
    required this.delay,
    required this.spread,
    required this.letter,
    required super.child,
  });

  final AnimationController animation;
  final double delay;
  final double spread;
  final double letter;

  @override
  _RenderLetterReveal createRenderObject(BuildContext context) =>
      _RenderLetterReveal(animation, delay, spread, letter);

  @override
  void updateRenderObject(BuildContext context, _RenderLetterReveal render) =>
      render
        ..delay = delay
        ..spread = spread
        ..letter = letter;
}

class _RenderLetterReveal extends RenderProxyBox {
  _RenderLetterReveal(this.animation, this.delay, this.spread, this.letter);

  final AnimationController animation;
  double delay;
  double spread;
  double letter;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    animation.removeListener(markNeedsPaint);
    super.detach();
  }

  RenderParagraph? get _paragraph {
    RenderObject? node = child;
    while (node != null && node is! RenderParagraph) {
      RenderObject? next;
      node.visitChildren((c) => next ??= c);
      node = next;
    }
    return node as RenderParagraph?;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final paragraph = _paragraph;
    if (animation.isCompleted || paragraph == null) {
      super.paint(context, offset);
      return;
    }
    final elapsed =
        animation.value * (animation.duration?.inMilliseconds ?? 0) - delay;
    if (elapsed <= 0) return;
    final length = paragraph.text.toPlainText().length;
    final origin =
        offset + paragraph.localToGlobal(Offset.zero, ancestor: this);
    final canvas = context.canvas;
    for (var i = 0; i < length; i++) {
      final start = length < 2 ? 0.0 : spread * i / (length - 1);
      final raw = ((elapsed - start) / letter).clamp(0.0, 1.0);
      if (raw <= 0) break;
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
      );
      if (boxes.isEmpty) continue;
      final t = HelpyMotion.easeOut.transform(raw);
      // Margen vertical para no cortar tildes ni trazos descendentes.
      final glyph = boxes.first.toRect();
      final box = Rect.fromLTRB(
        glyph.left,
        glyph.top - 4,
        glyph.right,
        glyph.bottom + 4,
      ).shift(origin);
      canvas.save();
      canvas.translate(0, glyph.height * 0.34 * (1 - t));
      canvas.clipRect(box);
      canvas.saveLayer(box, Paint()..color = Colors.black.withValues(alpha: t));
      canvas.translate(origin.dx, origin.dy);
      paragraph.paint(context, Offset.zero);
      canvas.restore();
      canvas.restore();
    }
  }
}

/// Número que cuenta hasta su valor al cargar y al cambiar.
class CountUp extends StatelessWidget {
  const CountUp(
    this.value, {
    super.key,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.textAlign,
  });

  final int value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: HelpyMotion.reduced(context) ? Duration.zero : HelpyMotion.data,
    curve: HelpyMotion.easeOut,
    builder: (_, shown, _) => Text(
      '$prefix${shown.round()}$suffix',
      maxLines: 1,
      textAlign: textAlign,
      semanticsLabel: '$prefix$value$suffix',
      style: (style ?? const TextStyle()).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}
