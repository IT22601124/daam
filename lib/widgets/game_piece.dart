import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/piece.dart';
import '../utils/app_colors.dart';

/// Tactile 3D-shaded Daam game piece rendered with [CustomPainter].
///
/// Supports both regular men and crowned Kings (*Dama*) with concentric turned
/// ridges, subtle specular lighting, selection glow, and optional forced-capture ring.
class GamePieceWidget extends StatelessWidget {
  const GamePieceWidget({
    super.key,
    required this.piece,
    required this.palette,
    required this.size,
    this.isSelected = false,
    this.isForcedHint = false,
    this.elevationScale = 1.0,
  });

  final Piece piece;
  final BoardPalette palette;
  final double size;
  final bool isSelected;
  final bool isForcedHint;
  final double elevationScale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GamePiecePainter(
          piece: piece,
          palette: palette,
          isSelected: isSelected,
          isForcedHint: isForcedHint,
          elevationScale: elevationScale,
        ),
      ),
    );
  }
}

class _GamePiecePainter extends CustomPainter {
  const _GamePiecePainter({
    required this.piece,
    required this.palette,
    required this.isSelected,
    required this.isForcedHint,
    required this.elevationScale,
  });

  final Piece piece;
  final BoardPalette palette;
  final bool isSelected;
  final bool isForcedHint;
  final double elevationScale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) * 0.42) * elevationScale;

    final isLight = piece.side == PlayerSide.light;
    final baseColor = isLight ? palette.lightPieceBase : palette.darkPieceBase;
    final edgeColor = isLight ? palette.lightPieceEdge : palette.darkPieceEdge;
    final innerColor =
        isLight ? palette.lightPieceInner : palette.darkPieceInner;

    // 1. Optional selection or mandatory-capture halo ring
    if (isSelected) {
      final glowPaint = Paint()
        ..color = palette.selectedGlow.withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(center, radius * 1.18, glowPaint);

      final ringPaint = Paint()
        ..color = palette.selectedGlow
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.8, size.width * 0.065);
      canvas.drawCircle(center, radius * 1.08, ringPaint);
    } else if (isForcedHint) {
      final ringPaint = Paint()
        ..color = palette.forcedPieceRing.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, size.width * 0.055);
      canvas.drawCircle(center, radius * 1.07, ringPaint);
    }

    // 2. Soft drop shadow underneath piece
    final shadowOffset = Offset(0, radius * 0.14 * elevationScale);
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.38)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.22);
    canvas.drawCircle(center + shadowOffset, radius * 0.98, shadowPaint);

    // 3. 3D thickness rim (bottom bevel)
    final rimPaint = Paint()..color = edgeColor;
    canvas.drawCircle(center + Offset(0, radius * 0.08), radius, rimPaint);

    // 4. Main turned body with radial lighting gradient
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.36),
        radius: 0.95,
        colors: [
          Color.lerp(baseColor, Colors.white, isLight ? 0.35 : 0.22)!,
          baseColor,
          edgeColor,
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, bodyPaint);

    // 5. Concentric lathe-turned grooves
    final outerGroovePaint = Paint()
      ..color = edgeColor.withValues(alpha: isLight ? 0.55 : 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, radius * 0.08);
    canvas.drawCircle(center, radius * 0.76, outerGroovePaint);

    final innerFillPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.25, 0.25),
        radius: 0.9,
        colors: [
          innerColor,
          baseColor,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.68));
    canvas.drawCircle(center, radius * 0.68, innerFillPaint);

    // 6. Specular highlight crescent on upper-left edge
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: isLight ? 0.45 : 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, radius * 0.07)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.86),
      math.pi * 1.05,
      math.pi * 0.55,
      false,
      highlightPaint,
    );

    // 7. Crown emblem for promoted Kings (Dama)
    if (piece.isKing) {
      _drawKingCrown(canvas, center, radius);
    } else {
      // Subtle inner medallion ring for regular men
      final dotPaint = Paint()
        ..color = edgeColor.withValues(alpha: isLight ? 0.35 : 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, radius * 0.06);
      canvas.drawCircle(center, radius * 0.38, dotPaint);
    }
  }

  void _drawKingCrown(Canvas canvas, Offset center, double radius) {
    // Golden outer aura ring for instant King readability on a 12x12 board
    final goldRing = Paint()
      ..color = palette.crownGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, radius * 0.11);
    canvas.drawCircle(center, radius * 0.78, goldRing);

    final w = radius * 0.96;
    final h = radius * 0.68;
    final left = center.dx - w / 2;
    final right = center.dx + w / 2;
    final bottom = center.dy + h * 0.45;
    final top = center.dy - h * 0.48;
    final midY = center.dy + h * 0.02;

    final path = Path()
      ..moveTo(left + w * 0.12, bottom)
      ..lineTo(left, top + h * 0.18)
      ..lineTo(left + w * 0.28, midY)
      ..lineTo(center.dx, top)
      ..lineTo(right - w * 0.28, midY)
      ..lineTo(right, top + h * 0.18)
      ..lineTo(right - w * 0.12, bottom)
      ..close();

    // Crown drop shadow
    canvas.save();
    canvas.translate(0, radius * 0.06);
    canvas.drawPath(
      path,
      Paint()..color = palette.crownShadow.withValues(alpha: 0.7),
    );
    canvas.restore();

    // Metallic gold gradient fill
    final crownFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFFFF59D),
          palette.crownGold,
          palette.crownShadow,
        ],
      ).createShader(Rect.fromLTRB(left, top, right, bottom));
    canvas.drawPath(path, crownFill);

    // Crown outline
    final crownBorder = Paint()
      ..color = palette.crownShadow
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, radius * 0.05)
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, crownBorder);

    // Base jewel bar
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        left + w * 0.1,
        bottom - h * 0.14,
        right - w * 0.1,
        bottom + h * 0.05,
      ),
      Radius.circular(radius * 0.05),
    );
    canvas.drawRRect(barRect, crownFill);
  }

  @override
  bool shouldRepaint(covariant _GamePiecePainter oldDelegate) {
    return oldDelegate.piece != piece ||
        oldDelegate.palette != palette ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.isForcedHint != isForcedHint ||
        oldDelegate.elevationScale != elevationScale;
  }
}
