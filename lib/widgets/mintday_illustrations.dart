import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/planner_models.dart';

/// Green dual-leaf rounded mark inspired by Mintday's top-left brand emblem
class MintdayLeafBadge extends StatelessWidget {
  final double size;
  const MintdayLeafBadge({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF102A1E),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: CustomPaint(painter: _LeafMarkPainter()),
    );
  }
}

class _LeafMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final leftLeaf = Path()
      ..moveTo(cx, cy + size.height * 0.24)
      ..quadraticBezierTo(cx - size.width * 0.34, cy + size.height * 0.04, cx - size.width * 0.22, cy - size.height * 0.22)
      ..quadraticBezierTo(cx - size.width * 0.02, cy - size.height * 0.14, cx, cy + size.height * 0.18)
      ..close();

    final rightLeaf = Path()
      ..moveTo(cx, cy + size.height * 0.24)
      ..quadraticBezierTo(cx + size.width * 0.34, cy + size.height * 0.02, cx + size.width * 0.24, cy - size.height * 0.24)
      ..quadraticBezierTo(cx + size.width * 0.02, cy - size.height * 0.12, cx, cy + size.height * 0.18)
      ..close();

    canvas.drawPath(leftLeaf, Paint()..color = const Color(0xFF8BE871));
    canvas.drawPath(rightLeaf, Paint()..color = const Color(0xFF53C968));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Flat-shaded forest-green wallet + peeking cards + floating gold ₹ coin
class MintdayWalletArt extends StatelessWidget {
  final double size;
  const MintdayWalletArt({super.key, this.size = 82});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _WalletPainter()),
    );
  }
}

class _WalletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w * 0.54, h * 0.55);
    canvas.rotate(-0.18);

    // Peeking cobalt card
    final blueCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.03, -h * 0.22), width: w * 0.46, height: h * 0.28),
      Radius.circular(w * 0.07),
    );
    canvas.drawRRect(blueCard, Paint()..color = const Color(0xFF3A73D9));
    // Card stripe
    canvas.drawRect(
      Rect.fromLTWH(-w * 0.20, -h * 0.29, w * 0.46, h * 0.055),
      Paint()..color = const Color(0xFF1F4EA8),
    );

    // Peeking warm cream/yellow card
    final yellowCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.08, -h * 0.14), width: w * 0.44, height: h * 0.24),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(yellowCard, Paint()..color = const Color(0xFFF6C453));

    // Wallet body
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, h * 0.06), width: w * 0.68, height: h * 0.46),
      Radius.circular(w * 0.12),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF1A6B42));

    // Subtle stitch highlight along top edge
    final stitchPaint = Paint()
      ..color = const Color(0x55A7F3A0)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(-w * 0.25, -h * 0.11), Offset(w * 0.25, -h * 0.11), stitchPaint);

    // Clasp flap
    final clasp = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, -h * 0.02, w * 0.22, h * 0.17),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(clasp, Paint()..color = const Color(0xFF2B8D58));
    canvas.drawCircle(Offset(w * 0.23, h * 0.065), w * 0.04, Paint()..color = const Color(0xFFD9F9B8));

    canvas.restore();

    // Floating gold coin top-left
    final coinCenter = Offset(w * 0.24, h * 0.24);
    canvas.drawCircle(coinCenter, w * 0.145, Paint()..color = const Color(0xFFE7A929));
    canvas.drawCircle(coinCenter, w * 0.118, Paint()..color = const Color(0xFFFAD161));
    final tp = TextPainter(
      text: TextSpan(
        text: '₹',
        style: TextStyle(
          color: const Color(0xFF8C5A05),
          fontSize: w * 0.14,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, coinCenter - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Smiling warm coral coffee mug with a crisp white heart & rising steam
class MintdayCoffeeArt extends StatelessWidget {
  final double size;
  const MintdayCoffeeArt({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CoffeeMugPainter()),
    );
  }
}

class _CoffeeMugPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft sparkles / steam
    final steamPaint = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = w * 0.036
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final s1 = Path()
      ..moveTo(w * 0.36, h * 0.22)
      ..quadraticBezierTo(w * 0.31, h * 0.14, w * 0.38, h * 0.08);
    final s2 = Path()
      ..moveTo(w * 0.54, h * 0.19)
      ..quadraticBezierTo(w * 0.59, h * 0.12, w * 0.52, h * 0.05);
    canvas.drawPath(s1, steamPaint);
    canvas.drawPath(s2, steamPaint);

    // Mug handle
    final handlePaint = Paint()
      ..color = const Color(0xFFE06D3B)
      ..strokeWidth = w * 0.085
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.62, h * 0.38, w * 0.24, h * 0.32),
      -math.pi / 2,
      math.pi,
      false,
      handlePaint,
    );

    // Mug cup body
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.16, h * 0.30, w * 0.56, h * 0.56),
      topLeft: Radius.circular(w * 0.08),
      topRight: Radius.circular(w * 0.08),
      bottomLeft: Radius.circular(w * 0.24),
      bottomRight: Radius.circular(w * 0.24),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFEA7642));

    // Rim + dark espresso top
    canvas.drawOval(
      Rect.fromLTWH(w * 0.16, h * 0.24, w * 0.56, h * 0.14),
      Paint()..color = const Color(0xFFFFEDE1),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * 0.21, h * 0.265, w * 0.46, h * 0.09),
      Paint()..color = const Color(0xFF4B281B),
    );

    // Little white heart on the mug
    final hx = w * 0.44;
    final hy = h * 0.60;
    final hs = w * 0.10;
    final heart = Path()
      ..moveTo(hx, hy + hs * 0.72)
      ..cubicTo(hx - hs * 1.3, hy - hs * 0.15, hx - hs * 0.65, hy - hs * 1.05, hx, hy - hs * 0.32)
      ..cubicTo(hx + hs * 0.65, hy - hs * 1.05, hx + hs * 1.3, hy - hs * 0.15, hx, hy + hs * 0.72)
      ..close();
    canvas.drawPath(heart, Paint()..color = const Color(0xFFFFF8F2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Retro camera vector illustration inspired by Mintday's "Camera fund" goal card
class MintdayCameraArt extends StatelessWidget {
  final double size;
  const MintdayCameraArt({super.key, this.size = 76});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: CustomPaint(painter: _CameraPainter()),
    );
  }
}

class _CameraPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-0.08);
    canvas.translate(-w / 2, -h / 2);

    // Top viewfinder bump & shutter button
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.30, h * 0.06, w * 0.34, h * 0.18), Radius.circular(w * 0.06)),
      Paint()..color = const Color(0xFFF6F2EB),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.14, h * 0.11, w * 0.12, h * 0.09), Radius.circular(w * 0.04)),
      Paint()..color = const Color(0xFFD9885B),
    );

    // Cream top band
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.06, h * 0.18, w * 0.88, h * 0.74), Radius.circular(w * 0.14)),
      Paint()..color = const Color(0xFFF6F2EB),
    );

    // Deep charcoal leather body
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.06, h * 0.36, w * 0.88, h * 0.56),
        bottomLeft: Radius.circular(w * 0.14),
        bottomRight: Radius.circular(w * 0.14),
      ),
      Paint()..color = const Color(0xFF21312D),
    );

    // Flash dot
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.73, h * 0.24, w * 0.12, h * 0.07), Radius.circular(w * 0.03)),
      Paint()..color = const Color(0xFF425953),
    );

    // Multi-ring turquoise camera lens
    final c = Offset(w * 0.50, h * 0.58);
    canvas.drawCircle(c, h * 0.27, Paint()..color = const Color(0xFFE7E2D8));
    canvas.drawCircle(c, h * 0.22, Paint()..color = const Color(0xFF172421));
    canvas.drawCircle(c, h * 0.16, Paint()..color = const Color(0xFF3E788C));
    canvas.drawCircle(c, h * 0.095, Paint()..color = const Color(0xFF112329));
    canvas.drawCircle(c + Offset(-h * 0.06, -h * 0.06), h * 0.04, Paint()..color = const Color(0xCCFFFFFF));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Smooth cobalt sparkline for the Mintday Home Spending/Plan mini card
class MintdaySparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;

  const MintdaySparkline({
    super.key,
    required this.values,
    this.color = const Color(0xFF2563EB),
    this.height = 38,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SparklinePainter(values: values, color: color)),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _SparklinePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.reduce(math.max).clamp(1.0, double.infinity);
    final minV = values.reduce(math.min);
    final span = (maxV - minV).abs() < 0.01 ? 1.0 : (maxV - minV);

    final pts = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * (size.width - 10) + 5;
      final norm = (values[i] - minV) / span;
      final y = size.height - 6 - norm * (size.height - 14);
      pts.add(Offset(x, y));
    }

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      final mid = Offset((pts[i - 1].dx + pts[i].dx) / 2, (pts[i - 1].dy + pts[i].dy) / 2);
      line.quadraticBezierTo(pts[i - 1].dx, pts[i - 1].dy, mid.dx, mid.dy);
    }
    line.lineTo(pts.last.dx, pts.last.dy);

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Highlighted white-ringed dot on last/peak point
    final focus = pts[pts.length - 2];
    canvas.drawCircle(focus, 5.5, Paint()..color = Colors.white);
    canvas.drawCircle(focus, 3.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) => oldDelegate.values != values || oldDelegate.color != color;
}

/// Iconic Mintday 10-block vertical pill segmented progress bar
class SegmentedMeter extends StatelessWidget {
  final double progress;
  final int segments;
  final Color activeColor;
  final Color inactiveColor;
  final double height;

  const SegmentedMeter({
    super.key,
    required this.progress,
    this.segments = 10,
    this.activeColor = const Color(0xFF33875F),
    this.inactiveColor = const Color(0xFFE2E9E4),
    this.height = 36,
  });

  @override
  Widget build(BuildContext context) {
    final filledCount = (progress.clamp(0.0, 1.0) * segments).round();
    return Row(
      children: List.generate(segments, (i) {
        final active = i < filledCount;
        return Expanded(
          child: AnimatedContainer(
            duration: Duration(milliseconds: 220 + (i * 22)),
            curve: Curves.easeOutCubic,
            height: height,
            margin: EdgeInsets.only(right: i == segments - 1 ? 0 : 5),
            decoration: BoxDecoration(
              color: active ? activeColor : inactiveColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }),
    );
  }
}

/// Scalloped paper receipt bottom clipper (Mintday Transaction detail card)
class ScallopedReceiptClipper extends CustomClipper<Path> {
  final double scallopRadius;
  final double topRadius;

  const ScallopedReceiptClipper({this.scallopRadius = 7.5, this.topRadius = 24});

  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, topRadius);
    path.quadraticBezierTo(0, 0, topRadius, 0);
    path.lineTo(size.width - topRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, topRadius);
    path.lineTo(size.width, size.height - scallopRadius);

    final count = (size.width / (scallopRadius * 2)).floor().clamp(6, 30);
    final step = size.width / count;
    for (int i = count; i > 0; i--) {
      final rightX = i * step;
      final midX = rightX - step / 2;
      final leftX = (i - 1) * step;
      path.quadraticBezierTo(midX, size.height - scallopRadius * 1.9, leftX, size.height - scallopRadius);
    }

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant ScallopedReceiptClipper oldClipper) =>
      oldClipper.scallopRadius != scallopRadius || oldClipper.topRadius != topRadius;
}

/// Smoothly interpolates Indian currency numbers whenever balance/savings change
class AnimatedMoneyText extends StatelessWidget {
  final double amount;
  final String currency;
  final TextStyle style;
  final String prefix;
  final bool hidden;

  const AnimatedMoneyText({
    super.key,
    required this.amount,
    required this.currency,
    required this.style,
    this.prefix = '',
    this.hidden = false,
  });

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return Text('$prefix$currency•••••', style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (_, val, __) {
        return Text(
          '$prefix${formatMoney(val, currency)}',
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}
