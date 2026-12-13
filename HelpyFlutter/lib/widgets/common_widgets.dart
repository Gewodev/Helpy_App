import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// Elegant Cupertino Progress Ring with Round Caps (Animated and Gradient)
class CupertinoRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color backgroundColor;
  final Widget? child;

  const CupertinoRing({
    super.key,
    required this.progress,
    required this.size,
    required this.strokeWidth,
    required this.color,
    required this.backgroundColor,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: ValueKey(progress),
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: progress),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutBack,
        builder: (context, animatedValue, _) {
          return CustomPaint(
            painter: _CupertinoRingPainter(
              progress: animatedValue,
              strokeWidth: strokeWidth,
              color: color,
              backgroundColor: backgroundColor,
            ),
            child: child != null ? Center(child: child) : null,
          );
        },
      ),
    );
  }
}

class _CupertinoRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color backgroundColor;

  _CupertinoRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    if (progress > 0) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final fgPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.8),
            color,
            color.withValues(alpha: 0.95),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect);

      final sweepAngle = 2 * 3.141592653589793 * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        rect,
        -3.141592653589793 / 2, // Start at top
        sweepAngle,
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CupertinoRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

// Reusable Macro Progress Card (Horizontal, Apple Health style)
Widget macroMiniCard(
  String title,
  String current,
  String max,
  double progress,
  IconData icon,
  Color color,
) {
  final progressPct = (progress * 100).toInt().clamp(0, 100);

  return Container(
    width: 124,
    decoration: BoxDecoration(
      color: iosCardLight,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: pureBlack.withValues(alpha: 0.04),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: pureBlack.withValues(alpha: 0.02),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 14, color: color),
            ),
            Text(
              '$progressPct%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const Spacer(),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: secondaryDarkText,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              current,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            Text(
              ' / $max',
              style: const TextStyle(
                fontSize: 11,
                color: mediumGray,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Mini Linear Progress Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 5,
            color: color,
            backgroundColor: color.withValues(alpha: 0.12),
          ),
        ),
      ],
    ),
  );
}

// Sleek iOS Food List Item
Widget foodItem(
  String name,
  String cals,
  String p,
  String c,
  String f, {
  VoidCallback? onDelete,
}) {
  return Container(
    decoration: BoxDecoration(
      color: iosCardLight,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: pureBlack.withValues(alpha: 0.04),
        width: 1,
      ),
    ),
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorCalories.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(CupertinoIcons.square_list, color: colorCalories, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: darkText,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  _macroDot(macroProtein),
                  Text(' P: $p', style: const TextStyle(fontSize: 12, color: secondaryDarkText)),
                  const SizedBox(width: 8),
                  _macroDot(macroCarbs),
                  Text(' C: $c', style: const TextStyle(fontSize: 12, color: secondaryDarkText)),
                  const SizedBox(width: 8),
                  _macroDot(macroFat),
                  Text(' G: $f', style: const TextStyle(fontSize: 12, color: secondaryDarkText)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              cals,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: darkText,
              ),
            ),
            if (onDelete != null)
              GestureDetector(
                onTap: onDelete,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    CupertinoIcons.delete,
                    size: 16,
                    color: iosRed.withValues(alpha: 0.8),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

Widget _macroDot(Color color) {
  return Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
    ),
  );
}

// Premium Grouped List Item Style
Widget settingItem(String title, String subtitle, {VoidCallback? onTap}) {
  return Container(
    decoration: BoxDecoration(
      color: iosCardLight,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: pureBlack.withValues(alpha: 0.04),
        width: 1,
      ),
    ),
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: darkText,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: secondaryDarkText,
          fontSize: 14,
        ),
      ),
      trailing: const Icon(
        CupertinoIcons.chevron_forward,
        color: mediumGray,
        size: 16,
      ),
    ),
  );
}

// Clean Black/Blue Action Button
Widget blackButton(String text, bool enabled, VoidCallback onClick) {
  return SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton(
      onPressed: enabled ? onClick : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: iosBlue,
        foregroundColor: pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 0,
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.41,
        ),
      ),
    ),
  );
}

InputDecoration blackInputDecoration(String label, {bool isNumber = false}) {
  return InputDecoration(
    labelText: label,
    alignLabelWithHint: true,
  );
}

Widget macroPillBox(String label, String value, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: iosCardLight,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: pureBlack.withValues(alpha: 0.04),
        width: 1,
      ),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: secondaryDarkText,
          ),
        ),
      ],
    ),
  );
}
