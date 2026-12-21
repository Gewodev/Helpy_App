import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Clean minimalist vector icons for 38 exact food categories.
/// Returns `null` when no exact food category matches (never returns generic icons).
Widget? buildExactFoodIcon(String rawName, {double size = 44}) {
  final kind = _matchFoodIconKind(rawName);
  if (kind == null) return null;
  return ExactFoodIcon(kind: kind, size: size);
}

enum FoodIconKind {
  egg,
  bread,
  fish,
  poultry,
  meat,
  rice,
  avocado,
  milk,
  yogurt,
  cheese,
  banana,
  apple,
  strawberry,
  citrus,
  tropicalFruit,
  cookie,
  coffeeTea,
  oats,
  pasta,
  potato,
  salad,
  tomato,
  broccoli,
  carrot,
  onionGarlic,
  legumes,
  nuts,
  oilButter,
  chocolate,
  juice,
  water,
  soup,
  sandwich,
  pizza,
  honeySugar,
  ham,
  corn,
  pepper,
}

String _normFoodName(String raw) => raw
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ü', 'u')
    .replaceAll('ñ', 'n');

const _foodRules = <({FoodIconKind kind, List<String> tokens})>[
  (
    kind: FoodIconKind.egg,
    tokens: ['huevo', 'clara', 'yema', 'omelette', 'tortilla de huevo'],
  ),
  (kind: FoodIconKind.pizza, tokens: ['pizza']),
  (
    kind: FoodIconKind.sandwich,
    tokens: [
      'sandwich',
      'sanguche',
      'hamburguesa',
      'burger',
      'triple',
      'pan con pollo',
      'pan con palta',
      'wrap',
    ],
  ),
  (
    kind: FoodIconKind.soup,
    tokens: ['sopa', 'caldo', 'aguadito', 'patasca', 'menestron', 'crema de'],
  ),
  (
    kind: FoodIconKind.fish,
    tokens: [
      'pescado',
      'atun',
      'salmon',
      'trucha',
      'merluza',
      'bonito',
      'caballa',
      'jurel',
      'ceviche',
      'camaron',
      'langostino',
      'pulpo',
      'sardina',
    ],
  ),
  (
    kind: FoodIconKind.poultry,
    tokens: [
      'pollo',
      'pavo',
      'pechuga',
      'gallina',
      'muslo de pollo',
      'pierna de pollo',
      'alita',
    ],
  ),
  (
    kind: FoodIconKind.ham,
    tokens: [
      'jamon',
      'salchicha',
      'chorizo',
      'tocino',
      'hot dog',
      'mortadela',
      'embutido',
      'salami',
    ],
  ),
  (
    kind: FoodIconKind.meat,
    tokens: [
      'carne',
      'res',
      'bistec',
      'lomo',
      'cerdo',
      'chancho',
      'cordero',
      'asado',
      'costilla',
      'higado',
      'chuleta',
    ],
  ),
  (kind: FoodIconKind.avocado, tokens: ['palta', 'aguacate', 'guacamole']),
  (kind: FoodIconKind.banana, tokens: ['platano', 'banano', 'banana']),
  (kind: FoodIconKind.apple, tokens: ['manzana']),
  (
    kind: FoodIconKind.strawberry,
    tokens: [
      'fresa',
      'frutilla',
      'arandano',
      'mora',
      'frambuesa',
      'frutos rojos',
      'cereza',
    ],
  ),
  (
    kind: FoodIconKind.citrus,
    tokens: ['naranja', 'mandarina', 'limon', 'lima', 'toronja', 'pomelo'],
  ),
  (
    kind: FoodIconKind.tropicalFruit,
    tokens: [
      'papaya',
      'mango',
      'pina',
      'uva',
      'pera',
      'durazno',
      'sandia',
      'melon',
      'lucuma',
      'maracuya',
      'kiwi',
    ],
  ),
  (kind: FoodIconKind.tomato, tokens: ['tomate']),
  (kind: FoodIconKind.broccoli, tokens: ['brocoli', 'coliflor']),
  (kind: FoodIconKind.carrot, tokens: ['zanahoria']),
  (
    kind: FoodIconKind.corn,
    tokens: ['choclo', 'maiz', 'elote', 'mazorca', 'humita'],
  ),
  (kind: FoodIconKind.pepper, tokens: ['pimiento', 'aji', 'rocoto']),
  (
    kind: FoodIconKind.onionGarlic,
    tokens: ['cebolla', 'ajo', 'kion', 'jengibre', 'poro'],
  ),
  (
    kind: FoodIconKind.salad,
    tokens: [
      'ensalada',
      'lechuga',
      'espinaca',
      'acelga',
      'pepino',
      'apio',
      'col',
      'verdura',
      'rucula',
      'albahaca',
      'culantro',
    ],
  ),
  (
    kind: FoodIconKind.bread,
    tokens: [
      'pan ',
      'pan integral',
      'pan frances',
      'pan molde',
      'pan ciabatta',
      'paneton',
      'tostada',
      'baguette',
      'croissant',
      'brioche',
      'panqueque',
    ],
  ),
  (
    kind: FoodIconKind.cookie,
    tokens: [
      'galleta',
      'cracker',
      'soda',
      'wafer',
      'bizcocho',
      'queque',
      'brownie',
      'muffin',
      'donut',
    ],
  ),
  (kind: FoodIconKind.chocolate, tokens: ['chocolate', 'cacao', 'cocoa']),
  (
    kind: FoodIconKind.pasta,
    tokens: [
      'pasta',
      'fideo',
      'tallarin',
      'espagueti',
      'macarron',
      'lasana',
      'ramen',
    ],
  ),
  (kind: FoodIconKind.rice, tokens: ['arroz', 'chaufa', 'risotto']),
  (
    kind: FoodIconKind.oats,
    tokens: [
      'avena',
      'granola',
      'cereal',
      'quinua',
      'quinoa',
      'kiwicha',
      'salvado',
      'muesli',
    ],
  ),
  (
    kind: FoodIconKind.potato,
    tokens: ['papa', 'camote', 'yuca', 'oca', 'olluco', 'pure de'],
  ),
  (
    kind: FoodIconKind.legumes,
    tokens: [
      'lenteja',
      'frejol',
      'frijol',
      'garbanzo',
      'pallares',
      'arveja',
      'haba',
      'soya',
      'tofu',
      'menestra',
      'tarwi',
    ],
  ),
  (
    kind: FoodIconKind.nuts,
    tokens: [
      'mani',
      'almendra',
      'nuez',
      'nueces',
      'pecana',
      'cashew',
      'avellana',
      'pistacho',
      'semilla',
      'chia',
      'linaza',
    ],
  ),
  (
    kind: FoodIconKind.cheese,
    tokens: [
      'queso',
      'requeson',
      'mozzarella',
      'parmesano',
      'cheddar',
      'ricotta',
    ],
  ),
  (kind: FoodIconKind.yogurt, tokens: ['yogur', 'yogurt', 'kefir']),
  (
    kind: FoodIconKind.milk,
    tokens: ['leche', 'bebida de almendra', 'bebida de soya'],
  ),
  (
    kind: FoodIconKind.coffeeTea,
    tokens: [
      'cafe',
      'espresso',
      'capuccino',
      'latte',
      'te ',
      'te verde',
      'infusion',
      'manzanilla',
      'matcha',
    ],
  ),
  (
    kind: FoodIconKind.juice,
    tokens: [
      'jugo',
      'zumo',
      'batido',
      'smoothie',
      'limonada',
      'chicha',
      'refresco',
      'nectar',
    ],
  ),
  (kind: FoodIconKind.water, tokens: ['agua']),
  (
    kind: FoodIconKind.oilButter,
    tokens: ['aceite', 'mantequilla', 'margarina', 'ghee'],
  ),
  (
    kind: FoodIconKind.honeySugar,
    tokens: ['miel', 'azucar', 'panela', 'mermelada', 'algarrobina'],
  ),
];

FoodIconKind? _matchFoodIconKind(String rawName) {
  final n = ' ${_normFoodName(rawName).trim()} ';
  if (n.trim().isEmpty) return null;
  if (n.trim() == 'pan' || n.contains(' pan ')) return FoodIconKind.bread;
  if (n.trim() == 'te' || n.contains(' te ')) return FoodIconKind.coffeeTea;
  for (final rule in _foodRules) {
    for (final token in rule.tokens) {
      if (n.contains(token)) return rule.kind;
    }
  }
  return null;
}

class ExactFoodIcon extends StatelessWidget {
  const ExactFoodIcon({super.key, required this.kind, this.size = 44});

  final FoodIconKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(kind);
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(size * 0.26),
          border: Border.all(color: palette.fg.withValues(alpha: 0.20)),
        ),
        child: CustomPaint(
          painter: _ExactFoodPainter(
            kind: kind,
            fg: palette.fg,
            accent: palette.accent,
          ),
        ),
      ),
    );
  }

  static ({Color bg, Color fg, Color accent}) _paletteFor(FoodIconKind kind) =>
      switch (kind) {
        FoodIconKind.egg => (
          bg: const Color(0xFFFFF8E1),
          fg: const Color(0xFFF59E0B),
          accent: const Color(0xFFFFFBEB),
        ),
        FoodIconKind.bread => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFB45309),
          accent: const Color(0xFFF59E0B),
        ),
        FoodIconKind.fish => (
          bg: const Color(0xFFE0F2FE),
          fg: const Color(0xFF0284C7),
          accent: const Color(0xFF38BDF8),
        ),
        FoodIconKind.poultry => (
          bg: const Color(0xFFFFEDD5),
          fg: const Color(0xFFC2410C),
          accent: const Color(0xFFFB923C),
        ),
        FoodIconKind.meat => (
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFB91C1C),
          accent: const Color(0xFFF87171),
        ),
        FoodIconKind.ham => (
          bg: const Color(0xFFFCE7F3),
          fg: const Color(0xFFBE185D),
          accent: const Color(0xFFF472B6),
        ),
        FoodIconKind.rice => (
          bg: const Color(0xFFF3F4F6),
          fg: const Color(0xFF4B5563),
          accent: const Color(0xFFFFFFFF),
        ),
        FoodIconKind.avocado => (
          bg: const Color(0xFFECFCCB),
          fg: const Color(0xFF4D7C0F),
          accent: const Color(0xFF92400E),
        ),
        FoodIconKind.milk => (
          bg: const Color(0xFFEFF6FF),
          fg: const Color(0xFF2563EB),
          accent: const Color(0xFFFFFFFF),
        ),
        FoodIconKind.yogurt => (
          bg: const Color(0xFFF5F3FF),
          fg: const Color(0xFF7C3AED),
          accent: const Color(0xFFDDD6FE),
        ),
        FoodIconKind.cheese => (
          bg: const Color(0xFFFEF9C3),
          fg: const Color(0xFFCA8A04),
          accent: const Color(0xFFFDE047),
        ),
        FoodIconKind.banana => (
          bg: const Color(0xFFFEFCE8),
          fg: const Color(0xFFCA8A04),
          accent: const Color(0xFFFACC15),
        ),
        FoodIconKind.apple => (
          bg: const Color(0xFFFEF2F2),
          fg: const Color(0xFFDC2626),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.strawberry => (
          bg: const Color(0xFFFFE4E6),
          fg: const Color(0xFFE11D48),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.citrus => (
          bg: const Color(0xFFFFF7ED),
          fg: const Color(0xFFEA580C),
          accent: const Color(0xFF22C55E),
        ),
        FoodIconKind.tropicalFruit => (
          bg: const Color(0xFFFFFBEB),
          fg: const Color(0xFFD97706),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.cookie => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFF92400E),
          accent: const Color(0xFF451A03),
        ),
        FoodIconKind.chocolate => (
          bg: const Color(0xFFF5EFE6),
          fg: const Color(0xFF5C3A21),
          accent: const Color(0xFF9A6B42),
        ),
        FoodIconKind.coffeeTea => (
          bg: const Color(0xFFF3ECE7),
          fg: const Color(0xFF6B4226),
          accent: const Color(0xFFA67B5B),
        ),
        FoodIconKind.oats => (
          bg: const Color(0xFFFEF9EC),
          fg: const Color(0xFFA16207),
          accent: const Color(0xFFEAB308),
        ),
        FoodIconKind.pasta => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFD97706),
          accent: const Color(0xFFFBBF24),
        ),
        FoodIconKind.potato => (
          bg: const Color(0xFFFDF4E3),
          fg: const Color(0xFF92400E),
          accent: const Color(0xFFD9A05B),
        ),
        FoodIconKind.corn => (
          bg: const Color(0xFFFEF9C3),
          fg: const Color(0xFFCA8A04),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.pepper => (
          bg: const Color(0xFFFEF2F2),
          fg: const Color(0xFFDC2626),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.salad => (
          bg: const Color(0xFFDCFCE7),
          fg: const Color(0xFF15803D),
          accent: const Color(0xFF4ADE80),
        ),
        FoodIconKind.tomato => (
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFDC2626),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.broccoli => (
          bg: const Color(0xFFDCFCE7),
          fg: const Color(0xFF166534),
          accent: const Color(0xFF22C55E),
        ),
        FoodIconKind.carrot => (
          bg: const Color(0xFFFFEDD5),
          fg: const Color(0xFFEA580C),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.onionGarlic => (
          bg: const Color(0xFFF3E8FF),
          fg: const Color(0xFF7E22CE),
          accent: const Color(0xFFC084FC),
        ),
        FoodIconKind.legumes => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFF9A3412),
          accent: const Color(0xFFD97706),
        ),
        FoodIconKind.nuts => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFF78350F),
          accent: const Color(0xFFB45309),
        ),
        FoodIconKind.oilButter => (
          bg: const Color(0xFFFEFCE8),
          fg: const Color(0xFFB45309),
          accent: const Color(0xFFFACC15),
        ),
        FoodIconKind.juice => (
          bg: const Color(0xFFFFEDD5),
          fg: const Color(0xFFEA580C),
          accent: const Color(0xFFFDBA74),
        ),
        FoodIconKind.water => (
          bg: const Color(0xFFE0F2FE),
          fg: const Color(0xFF0284C7),
          accent: const Color(0xFF7DD3FC),
        ),
        FoodIconKind.soup => (
          bg: const Color(0xFFFFF7ED),
          fg: const Color(0xFFC2410C),
          accent: const Color(0xFFF59E0B),
        ),
        FoodIconKind.sandwich => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFB45309),
          accent: const Color(0xFF16A34A),
        ),
        FoodIconKind.pizza => (
          bg: const Color(0xFFFFF7ED),
          fg: const Color(0xFFDC2626),
          accent: const Color(0xFFFACC15),
        ),
        FoodIconKind.honeySugar => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFD97706),
          accent: const Color(0xFFF59E0B),
        ),
      };
}

class _ExactFoodPainter extends CustomPainter {
  const _ExactFoodPainter({
    required this.kind,
    required this.fg,
    required this.accent,
  });

  final FoodIconKind kind;
  final Color fg;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.save();
    canvas.scale(s / 32.0);
    final fill = Paint()
      ..color = fg
      ..style = PaintingStyle.fill;
    final acc = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = fg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case FoodIconKind.egg:
        final white = Path()
          ..addOval(
            Rect.fromCenter(
              center: const Offset(16, 16.5),
              width: 20,
              height: 17,
            ),
          );
        canvas.drawPath(white, acc);
        canvas.drawPath(white, stroke..strokeWidth = 1.5);
        canvas.drawCircle(const Offset(16, 16.5), 4.6, fill);
      case FoodIconKind.bread:
        final loaf = Path()
          ..moveTo(7, 15)
          ..quadraticBezierTo(5, 8.5, 16, 8.5)
          ..quadraticBezierTo(27, 8.5, 25, 15)
          ..lineTo(24, 22.5)
          ..quadraticBezierTo(24, 24, 22, 24)
          ..lineTo(10, 24)
          ..quadraticBezierTo(8, 24, 8, 22.5)
          ..close();
        canvas.drawPath(loaf, acc);
        canvas.drawPath(loaf, stroke..strokeWidth = 1.8);
        canvas.drawLine(
          const Offset(12, 12.5),
          const Offset(13.5, 14.5),
          stroke,
        );
        canvas.drawLine(
          const Offset(18, 12.5),
          const Offset(19.5, 14.5),
          stroke,
        );
      case FoodIconKind.fish:
        final body = Path()
          ..moveTo(6, 16)
          ..quadraticBezierTo(14, 8.5, 23, 16)
          ..quadraticBezierTo(14, 23.5, 6, 16)
          ..close();
        final tail = Path()
          ..moveTo(21.5, 16)
          ..lineTo(27, 11.5)
          ..lineTo(27, 20.5)
          ..close();
        canvas.drawPath(body, fill);
        canvas.drawPath(tail, acc);
        canvas.drawCircle(
          const Offset(11.5, 15),
          1.4,
          Paint()..color = Colors.white,
        );
      case FoodIconKind.poultry:
        final drum = Path()
          ..moveTo(11, 20)
          ..lineTo(20, 11)
          ..addOval(
            Rect.fromCircle(center: const Offset(12.5, 18.5), radius: 5.8),
          );
        canvas.drawLine(
          const Offset(16, 15),
          const Offset(22.5, 8.5),
          Paint()
            ..color = const Color(0xFFFFFBEB)
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          const Offset(23.5, 9.5),
          2.1,
          Paint()..color = const Color(0xFFFFFBEB),
        );
        canvas.drawCircle(
          const Offset(21.5, 7.5),
          2.1,
          Paint()..color = const Color(0xFFFFFBEB),
        );
        canvas.drawPath(drum, fill);
      case FoodIconKind.meat:
      case FoodIconKind.ham:
        final steak = RRect.fromRectAndCorners(
          const Rect.fromLTWH(6.5, 10, 19, 12.5),
          topLeft: const Radius.circular(8),
          topRight: const Radius.circular(6),
          bottomLeft: const Radius.circular(6),
          bottomRight: const Radius.circular(9),
        );
        canvas.drawRRect(steak, fill);
        canvas.drawCircle(
          const Offset(13.5, 16),
          3.0,
          Paint()..color = Colors.white.withValues(alpha: 0.78),
        );
      case FoodIconKind.avocado:
        final outer = Path()
          ..moveTo(16, 6.5)
          ..cubicTo(20.5, 6.5, 24, 14, 24, 19.2)
          ..cubicTo(24, 23.4, 20.5, 26, 16, 26)
          ..cubicTo(11.5, 26, 8, 23.4, 8, 19.2)
          ..cubicTo(8, 14, 11.5, 6.5, 16, 6.5)
          ..close();
        canvas.drawPath(outer, fill);
        final inner = Path()
          ..moveTo(16, 9.2)
          ..cubicTo(19, 9.2, 21.5, 15, 21.5, 19)
          ..cubicTo(21.5, 22, 19, 23.6, 16, 23.6)
          ..cubicTo(13, 23.6, 10.5, 22, 10.5, 19)
          ..cubicTo(10.5, 15, 13, 9.2, 16, 9.2)
          ..close();
        canvas.drawPath(inner, Paint()..color = const Color(0xFFD9F99D));
        canvas.drawCircle(const Offset(16, 19), 3.2, acc);
      case FoodIconKind.banana:
        final b = Path()
          ..moveTo(9, 21)
          ..quadraticBezierTo(18, 24, 24, 10.5)
          ..quadraticBezierTo(20, 17.5, 10.5, 18.2)
          ..close();
        canvas.drawPath(b, acc);
        canvas.drawPath(b, stroke..strokeWidth = 1.6);
      case FoodIconKind.apple:
      case FoodIconKind.tomato:
        canvas.drawCircle(const Offset(16, 18), 8.0, fill);
        canvas.drawLine(
          const Offset(16, 10.5),
          const Offset(16.8, 6.5),
          stroke..color = accent,
        );
        canvas.drawOval(const Rect.fromLTWH(16.5, 6.5, 5.5, 3.0), acc);
      case FoodIconKind.strawberry:
        final berry = Path()
          ..moveTo(16, 25)
          ..cubicTo(9, 21, 7.5, 12.5, 16, 11.5)
          ..cubicTo(24.5, 12.5, 23, 21, 16, 25)
          ..close();
        canvas.drawPath(berry, fill);
        canvas.drawOval(const Rect.fromLTWH(11.5, 8.2, 9, 4.2), acc);
        for (final p in const [
          Offset(13.5, 15),
          Offset(18.5, 15),
          Offset(16, 19.5),
        ]) {
          canvas.drawCircle(p, 0.9, Paint()..color = Colors.white);
        }
      case FoodIconKind.citrus:
      case FoodIconKind.tropicalFruit:
        canvas.drawCircle(const Offset(16, 17.5), 8.2, fill);
        canvas.drawCircle(
          const Offset(16, 17.5),
          5.6,
          Paint()..color = Colors.white.withValues(alpha: 0.3),
        );
        canvas.drawOval(const Rect.fromLTWH(16, 6.5, 5.5, 3.0), acc);
      case FoodIconKind.cookie:
        canvas.drawCircle(const Offset(16, 16), 9.0, fill);
        for (final p in const [
          Offset(13, 13),
          Offset(19, 13.5),
          Offset(15, 19),
          Offset(20, 19),
          Offset(12, 18),
        ]) {
          canvas.drawCircle(p, 1.5, acc);
        }
      case FoodIconKind.chocolate:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(8, 7, 16, 18),
            const Radius.circular(3),
          ),
          fill,
        );
        final line = Paint()
          ..color = accent
          ..strokeWidth = 1.4;
        canvas.drawLine(const Offset(16, 7), const Offset(16, 25), line);
        canvas.drawLine(const Offset(8, 13), const Offset(24, 13), line);
        canvas.drawLine(const Offset(8, 19), const Offset(24, 19), line);
      case FoodIconKind.milk:
        final carton = Path()
          ..moveTo(10, 12)
          ..lineTo(12, 7)
          ..lineTo(20, 7)
          ..lineTo(22, 12)
          ..lineTo(22, 24.5)
          ..lineTo(10, 24.5)
          ..close();
        canvas.drawPath(carton, acc);
        canvas.drawPath(carton, stroke..strokeWidth = 1.8);
        canvas.drawLine(const Offset(10, 12.5), const Offset(22, 12.5), stroke);
        canvas.drawCircle(const Offset(16, 18.5), 2.5, fill);
      case FoodIconKind.yogurt:
        final cup = Path()
          ..moveTo(9, 12)
          ..lineTo(23, 12)
          ..lineTo(20.5, 24.5)
          ..lineTo(11.5, 24.5)
          ..close();
        canvas.drawPath(cup, acc);
        canvas.drawPath(cup, stroke..strokeWidth = 1.8);
        canvas.drawRect(const Rect.fromLTWH(8, 9.5, 16, 3), fill);
      case FoodIconKind.cheese:
        final wedge = Path()
          ..moveTo(6.5, 21)
          ..lineTo(25.5, 21)
          ..lineTo(22, 10)
          ..close();
        canvas.drawPath(wedge, acc);
        canvas.drawPath(wedge, stroke..strokeWidth = 1.8);
        canvas.drawCircle(const Offset(16, 18), 1.6, fill);
        canvas.drawCircle(const Offset(20.5, 16.5), 1.2, fill);
      case FoodIconKind.rice:
      case FoodIconKind.oats:
      case FoodIconKind.soup:
        canvas.drawArc(
          const Rect.fromLTWH(6.5, 9, 19, 16),
          0,
          math.pi,
          true,
          fill,
        );
        canvas.drawArc(
          const Rect.fromLTWH(8, 7, 16, 14),
          math.pi,
          math.pi,
          true,
          acc,
        );
        if (kind == FoodIconKind.soup) {
          canvas.drawLine(
            const Offset(13, 6.5),
            const Offset(13, 9.5),
            stroke..strokeWidth = 1.5,
          );
          canvas.drawLine(
            const Offset(19, 6.5),
            const Offset(19, 9.5),
            stroke..strokeWidth = 1.5,
          );
        }
      case FoodIconKind.coffeeTea:
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(8, 12, 13, 12),
            bottomLeft: const Radius.circular(5),
            bottomRight: const Radius.circular(5),
          ),
          fill,
        );
        canvas.drawArc(
          const Rect.fromLTWH(18.5, 14, 6, 6),
          -math.pi / 2,
          math.pi,
          false,
          stroke..strokeWidth = 2,
        );
        canvas.drawLine(
          const Offset(12.5, 7),
          const Offset(12.5, 10),
          stroke..strokeWidth = 1.4,
        );
        canvas.drawLine(
          const Offset(16.5, 6),
          const Offset(16.5, 10),
          stroke..strokeWidth = 1.4,
        );
      case FoodIconKind.pasta:
        canvas.drawArc(
          const Rect.fromLTWH(6.5, 12, 19, 13),
          0,
          math.pi,
          true,
          fill,
        );
        canvas.drawArc(
          const Rect.fromLTWH(9, 8.5, 14, 8),
          math.pi,
          math.pi,
          false,
          stroke
            ..color = accent
            ..strokeWidth = 2.0,
        );
        canvas.drawArc(
          const Rect.fromLTWH(10.5, 11, 11, 6),
          math.pi,
          math.pi,
          false,
          stroke
            ..color = fg
            ..strokeWidth = 1.8,
        );
      case FoodIconKind.potato:
      case FoodIconKind.onionGarlic:
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(16, 16.5),
            width: 19,
            height: 14,
          ),
          fill,
        );
        canvas.drawCircle(const Offset(12, 14.5), 1.0, acc);
        canvas.drawCircle(const Offset(19, 18.5), 1.1, acc);
      case FoodIconKind.corn:
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(16, 14.5),
            width: 9.5,
            height: 16,
          ),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 25)
            ..quadraticBezierTo(9, 22, 10, 14)
            ..quadraticBezierTo(13, 18, 16, 23)
            ..quadraticBezierTo(19, 18, 22, 14)
            ..quadraticBezierTo(23, 22, 16, 25)
            ..close(),
          acc,
        );
      case FoodIconKind.broccoli:
        canvas.drawRect(const Rect.fromLTWH(14, 17, 4, 8), acc);
        canvas.drawCircle(const Offset(12, 14), 4.5, fill);
        canvas.drawCircle(const Offset(20, 14), 4.5, fill);
        canvas.drawCircle(const Offset(16, 11.5), 5.0, fill);
      case FoodIconKind.carrot:
        final root = Path()
          ..moveTo(11, 24)
          ..lineTo(22.5, 14)
          ..lineTo(18, 9.5)
          ..close();
        canvas.drawPath(root, fill);
        canvas.drawLine(
          const Offset(20, 12),
          const Offset(25, 7),
          stroke
            ..color = accent
            ..strokeWidth = 2.0,
        );
        canvas.drawLine(
          const Offset(19, 11),
          const Offset(21, 6.5),
          stroke
            ..color = accent
            ..strokeWidth = 1.8,
        );
      case FoodIconKind.salad:
      case FoodIconKind.pepper:
        final leaf = Path()
          ..moveTo(16, 25)
          ..cubicTo(6, 22, 6, 9, 16, 7)
          ..cubicTo(26, 9, 26, 22, 16, 25)
          ..close();
        canvas.drawPath(leaf, fill);
        canvas.drawLine(
          const Offset(16, 24),
          const Offset(16, 10.5),
          stroke
            ..color = accent
            ..strokeWidth = 1.6,
        );
      case FoodIconKind.legumes:
      case FoodIconKind.nuts:
        for (final p in const [
          Offset(11.5, 17.5),
          Offset(20.5, 17.5),
          Offset(16, 12),
        ]) {
          canvas.drawOval(
            Rect.fromCenter(center: p, width: 7.5, height: 6),
            fill,
          );
        }
      case FoodIconKind.oilButter:
      case FoodIconKind.honeySugar:
        final drop = Path()
          ..moveTo(16, 6.5)
          ..cubicTo(22.5, 14.5, 23.5, 20, 21, 23.2)
          ..cubicTo(18.5, 26, 13.5, 26, 11, 23.2)
          ..cubicTo(8.5, 20, 9.5, 14.5, 16, 6.5)
          ..close();
        canvas.drawPath(drop, acc);
        canvas.drawPath(drop, stroke..strokeWidth = 1.6);
      case FoodIconKind.juice:
        final glass = Path()
          ..moveTo(10, 10)
          ..lineTo(22, 10)
          ..lineTo(20, 25)
          ..lineTo(12, 25)
          ..close();
        canvas.drawPath(glass, acc);
        canvas.drawPath(glass, stroke..strokeWidth = 1.8);
        canvas.drawLine(
          const Offset(17, 11),
          const Offset(20.5, 6),
          stroke..strokeWidth = 1.8,
        );
      case FoodIconKind.water:
        final drop = Path()
          ..moveTo(16, 6)
          ..cubicTo(23, 14.5, 24, 20.5, 21, 23.8)
          ..cubicTo(18.4, 26.2, 13.6, 26.2, 11, 23.8)
          ..cubicTo(8, 20.5, 9, 14.5, 16, 6)
          ..close();
        canvas.drawPath(drop, fill);
        canvas.drawOval(const Rect.fromLTWH(12.2, 16.5, 2.2, 4.2), acc);
      case FoodIconKind.sandwich:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7, 11, 18, 5),
            const Radius.circular(3),
          ),
          fill,
        );
        canvas.drawRect(const Rect.fromLTWH(7, 16.5, 18, 2.2), acc);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7, 19.2, 18, 4),
            const Radius.circular(2.5),
          ),
          fill,
        );
      case FoodIconKind.pizza:
        final slice = Path()
          ..moveTo(16, 25.5)
          ..lineTo(7, 9.5)
          ..quadraticBezierTo(16, 5.5, 25, 9.5)
          ..close();
        canvas.drawPath(slice, acc);
        canvas.drawPath(slice, stroke..strokeWidth = 1.8);
        canvas.drawCircle(const Offset(14.5, 14), 1.6, fill);
        canvas.drawCircle(const Offset(18.5, 16), 1.4, fill);
        canvas.drawCircle(const Offset(16, 19.5), 1.3, fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ExactFoodPainter old) =>
      old.kind != kind || old.fg != fg || old.accent != accent;
}
