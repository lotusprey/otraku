import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:otraku/extension/card_extension.dart';
import 'package:otraku/util/theming.dart';

class PieChart extends StatelessWidget {
  const PieChart({required this.title, required this.categories, required this.highContrast});

  final String title;
  final List<(String key, int val)> categories;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);

    final container = CardExtension.highContrast(highContrast)(
      child: Row(
        mainAxisSize: MediaQuery.sizeOf(context).width > 420 ? .min : .max,
        mainAxisAlignment: .spaceBetween,
        spacing: Theming.offset,
        children: [
          Expanded(
            child: Padding(
              padding: const .all(Theming.offset),
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: .circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.5, -0.5),
                      radius: 0.8,
                      colors: [colorScheme.primary, colorScheme.primary.withAlpha(100)],
                      stops: const [0.5, 1.0],
                    ),
                  ),
                  child: CustomPaint(foregroundPainter: _PieLines(colorScheme.surface, categories)),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const .only(top: 5, bottom: 5, right: Theming.offset),
              itemCount: categories.length,
              itemBuilder: (context, i) => Padding(
                padding: const .symmetric(vertical: 5),
                child: Row(
                  spacing: 5,
                  children: [
                    Expanded(child: Text(categories[i].$1)),
                    Text(categories[i].$2.toString(), style: TextTheme.of(context).labelMedium),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      spacing: 5,
      children: [
        Text(title, style: TextTheme.of(context).titleSmall),
        Expanded(child: container),
      ],
    );
  }
}

/// The lines drawn over the [PieChart] to
/// make the [categories] distinguishable.
class _PieLines extends CustomPainter {
  _PieLines(this.colour, this.categories);

  final Color colour;
  final List<(String key, int val)> categories;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;

    double total = 0.0;
    for (final c in categories) {
      total += c.$2;
    }

    final radius = math.min(size.width, size.height) / 2;
    final center = Offset(radius, radius);
    final offset = math.pi * 2 - categories.length * 0.05;
    double angle = math.pi;

    for (int i = 0; i < categories.length; i++) {
      angle -= 0.05 + (categories[i].$2 / total) * offset;

      final point = Offset(
        center.dx + radius * math.sin(angle),
        center.dy + radius * math.cos(angle),
      );

      canvas.drawLine(center, point, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PieLines oldDelegate) => false;
}
