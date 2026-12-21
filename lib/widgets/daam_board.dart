import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/board.dart';
import '../models/move.dart';
import '../models/piece.dart';
import '../utils/app_colors.dart';
import 'game_piece.dart';

/// Interactive Sri Lankan Daam board rendered with [CustomPainter] and smooth
/// animated piece hops.
///
/// Supports arbitrary configured board sizes (default 12x12 with bottom-left
/// dark square), coordinate labels, last-move highlights, mandatory capture
/// hints, valid move/capture indicators, and multi-jump hop animations.
class DaamBoard extends StatelessWidget {
  const DaamBoard({
    super.key,
    required this.board,
    required this.palette,
    required this.onSquareTapped,
    this.selectedPosition,
    this.validDestinations = const {},
    this.captureDestinations = const {},
    this.previewPaths = const [],
    this.forcedCaptureOrigins = const {},
    this.lastMove,
    this.showCoordinates = true,
    this.showHints = true,
    this.isInteractive = true,
    this.flipBoard = false,
    this.animatingPiece,
    this.animatingMove,
    this.animationProgress = 1.0,
    this.pendingCapturedPieces = const {},
  });

  final Board board;
  final BoardPalette palette;
  final ValueChanged<BoardPosition> onSquareTapped;
  final BoardPosition? selectedPosition;
  final Set<BoardPosition> validDestinations;
  final Set<BoardPosition> captureDestinations;
  final List<List<BoardPosition>> previewPaths;
  final Set<BoardPosition> forcedCaptureOrigins;
  final Move? lastMove;
  final bool showCoordinates;
  final bool showHints;
  final bool isInteractive;

  /// When true, renders the board rotated 180° so Dark plays from the bottom.
  final bool flipBoard;

  /// Optional currently-animating piece (for smooth hop-by-hop movement).
  final Piece? animatingPiece;
  final Move? animatingMove;

  /// Normalized progress `[0.0 .. 1.0]` along [animatingMove.path].
  final double animationProgress;

  /// Captured pieces temporarily kept visible during a multi-jump animation
  /// to visually reflect the traditional delayed-removal rule.
  final Map<BoardPosition, Piece> pendingCapturedPieces;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalSize =
              math.min(constraints.maxWidth, constraints.maxHeight);
          final framePadding = showCoordinates
              ? math.max(14.0, totalSize * 0.044)
              : math.max(8.0, totalSize * 0.025);
          final gridSize = totalSize - framePadding * 2;
          final cellSize = gridSize / board.size;

          return Container(
            width: totalSize,
            height: totalSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: isInteractive
                    ? (details) => _handleTap(
                          details.localPosition,
                          framePadding,
                          cellSize,
                        )
                    : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. CustomPainter board grid, frame, coordinates & highlights
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _DaamBoardPainter(
                          board: board,
                          palette: palette,
                          framePadding: framePadding,
                          selectedPosition: selectedPosition,
                          validDestinations: validDestinations,
                          captureDestinations: captureDestinations,
                          previewPaths: previewPaths,
                          forcedCaptureOrigins:
                              showHints ? forcedCaptureOrigins : const {},
                          lastMove: lastMove,
                          showCoordinates: showCoordinates,
                          flipBoard: flipBoard,
                        ),
                      ),
                    ),

                    // 2. Pending captured pieces (visible during hop animation, fading at end)
                    for (final entry in pendingCapturedPieces.entries)
                      _buildPositionedPiece(
                        pos: entry.key,
                        piece: entry.value,
                        framePadding: framePadding,
                        cellSize: cellSize,
                        opacity: animationProgress > 0.85
                            ? ((1.0 - animationProgress) / 0.15).clamp(0.0, 1.0)
                            : 0.82,
                      ),

                    // 3. Static pieces on the board (excluding animating piece's destination)
                    for (final entry in board.allPieces)
                      if (!(animatingPiece != null &&
                          animatingMove != null &&
                          entry.key == animatingMove!.to))
                        _buildPositionedPiece(
                          pos: entry.key,
                          piece: entry.value,
                          framePadding: framePadding,
                          cellSize: cellSize,
                          isSelected: selectedPosition == entry.key,
                          isForcedHint: showHints &&
                              selectedPosition == null &&
                              forcedCaptureOrigins.contains(entry.key),
                        ),

                    // 4. Smoothly animating piece sliding/hopping along move.path
                    if (animatingPiece != null && animatingMove != null)
                      _buildAnimatingPiece(
                        piece: animatingPiece!,
                        move: animatingMove!,
                        progress: animationProgress,
                        framePadding: framePadding,
                        cellSize: cellSize,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleTap(Offset localPosition, double framePadding, double cellSize) {
    final dx = localPosition.dx - framePadding;
    final dy = localPosition.dy - framePadding;
    final gridSize = cellSize * board.size;

    if (dx < 0 || dy < 0 || dx >= gridSize || dy >= gridSize) {
      return;
    }

    final visualCol = (dx / cellSize).floor().clamp(0, board.size - 1);
    final visualRow = (dy / cellSize).floor().clamp(0, board.size - 1);
    final row = flipBoard ? board.size - 1 - visualRow : visualRow;
    final col = flipBoard ? board.size - 1 - visualCol : visualCol;
    onSquareTapped(BoardPosition(row, col));
  }

  double _visualRow(double row) => flipBoard ? (board.size - 1) - row : row;
  double _visualCol(double col) => flipBoard ? (board.size - 1) - col : col;

  Widget _buildPositionedPiece({
    required BoardPosition pos,
    required Piece piece,
    required double framePadding,
    required double cellSize,
    bool isSelected = false,
    bool isForcedHint = false,
    double opacity = 1.0,
  }) {
    final left = framePadding + _visualCol(pos.col.toDouble()) * cellSize;
    final top = framePadding + _visualRow(pos.row.toDouble()) * cellSize;

    return Positioned(
      left: left,
      top: top,
      width: cellSize,
      height: cellSize,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: GamePieceWidget(
            piece: piece,
            palette: palette,
            size: cellSize,
            isSelected: isSelected,
            isForcedHint: isForcedHint,
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatingPiece({
    required Piece piece,
    required Move move,
    required double progress,
    required double framePadding,
    required double cellSize,
  }) {
    final path = move.path;
    final segments = math.max(1, path.length - 1);
    final scaled = (progress.clamp(0.0, 1.0)) * segments;
    final segIndex = scaled.floor().clamp(0, segments - 1);
    final localT = Curves.easeInOutCubic.transform(
      (scaled - segIndex).clamp(0.0, 1.0),
    );

    final start = path[segIndex];
    final end = path[math.min(segIndex + 1, path.length - 1)];

    final row = start.row + (end.row - start.row) * localT;
    final col = start.col + (end.col - start.col) * localT;

    // Gentle parabolic lift during jumps for tactile board-game polish
    final arc = math.sin(localT * math.pi);
    final liftScale = 1.0 + (move.isCapture ? 0.16 : 0.08) * arc;
    final liftDy = -(move.isCapture ? cellSize * 0.16 : cellSize * 0.07) * arc;

    final left = framePadding + _visualCol(col) * cellSize;
    final top = framePadding + _visualRow(row) * cellSize + liftDy;

    return Positioned(
      left: left,
      top: top,
      width: cellSize,
      height: cellSize,
      child: IgnorePointer(
        child: GamePieceWidget(
          piece: piece,
          palette: palette,
          size: cellSize,
          elevationScale: liftScale,
        ),
      ),
    );
  }
}

class _DaamBoardPainter extends CustomPainter {
  const _DaamBoardPainter({
    required this.board,
    required this.palette,
    required this.framePadding,
    required this.selectedPosition,
    required this.validDestinations,
    required this.captureDestinations,
    required this.previewPaths,
    required this.forcedCaptureOrigins,
    required this.lastMove,
    required this.showCoordinates,
    required this.flipBoard,
  });

  final Board board;
  final BoardPalette palette;
  final double framePadding;
  final BoardPosition? selectedPosition;
  final Set<BoardPosition> validDestinations;
  final Set<BoardPosition> captureDestinations;
  final List<List<BoardPosition>> previewPaths;
  final Set<BoardPosition> forcedCaptureOrigins;
  final Move? lastMove;
  final bool showCoordinates;
  final bool flipBoard;

  @override
  void paint(Canvas canvas, Size size) {
    final boardRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gridSize = size.width - framePadding * 2;
    final cellSize = gridSize / board.size;

    // 1. Outer carved wooden/metallic frame
    final framePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.frameHighlight,
          palette.frameInner,
          palette.frameOuter,
        ],
      ).createShader(boardRect);
    canvas.drawRect(boardRect, framePaint);

    // Subtle inner bevel around playable grid
    final gridRect =
        Rect.fromLTWH(framePadding, framePadding, gridSize, gridSize);
    final innerBevelPaint = Paint()
      ..color = palette.frameOuter.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRect(gridRect.inflate(1.2), innerBevelPaint);

    // 2. Draw board squares
    final lightPaint = Paint()..color = palette.lightSquare;
    final darkPaint = Paint()..color = palette.darkSquare;
    final grainPaint = Paint()
      ..color = palette.darkSquareGrain.withValues(alpha: 0.42)
      ..strokeWidth = 1.0;

    for (int r = 0; r < board.size; r++) {
      for (int c = 0; c < board.size; c++) {
        final boardRow = flipBoard ? board.size - 1 - r : r;
        final boardCol = flipBoard ? board.size - 1 - c : c;
        final rect = Rect.fromLTWH(
          framePadding + c * cellSize,
          framePadding + r * cellSize,
          cellSize,
          cellSize,
        );
        final isDark = board.isDarkSquare(boardRow, boardCol);
        canvas.drawRect(rect, isDark ? darkPaint : lightPaint);

        // Subtle tactile texture lines on dark playable squares
        if (isDark) {
          canvas.drawLine(
            Offset(rect.left + 2, rect.top + cellSize * 0.32),
            Offset(rect.right - 2, rect.top + cellSize * 0.32),
            grainPaint,
          );
          canvas.drawLine(
            Offset(rect.left + 2, rect.top + cellSize * 0.68),
            Offset(rect.right - 2, rect.top + cellSize * 0.68),
            grainPaint,
          );
        }
      }
    }

    // 3. Last move origin & destination tint
    if (lastMove != null) {
      final lastMovePaint = Paint()..color = palette.lastMoveTint;
      for (final pos in [lastMove!.from, lastMove!.to]) {
        canvas.drawRect(
          _squareRect(pos, cellSize),
          lastMovePaint,
        );
      }
    }

    // 3b. High-contrast forced capture square highlight
    if (forcedCaptureOrigins.isNotEmpty) {
      final fillPaint = Paint()
        ..color = palette.captureTarget.withValues(alpha: 0.24);
      final borderPaint = Paint()
        ..color = palette.captureTarget
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      for (final pos in forcedCaptureOrigins) {
        if (pos == selectedPosition) continue;
        final rect = _squareRect(pos, cellSize);
        canvas.drawRect(rect, fillPaint);
        canvas.drawRect(rect.deflate(1.1), borderPaint);
      }
    }

    // 4. Selected square highlight
    if (selectedPosition != null) {
      final selectedRect = _squareRect(selectedPosition!, cellSize);
      canvas.drawRect(
        selectedRect,
        Paint()..color = palette.selectedGlow.withValues(alpha: 0.28),
      );
      canvas.drawRect(
        selectedRect.deflate(1),
        Paint()
          ..color = palette.selectedGlow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // 5. Preview diagonal path lines for selected piece captures
    if (previewPaths.isNotEmpty) {
      final pathPaint = Paint()
        ..color = palette.captureTarget.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.8, cellSize * 0.08)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final path in previewPaths) {
        if (path.length < 2) continue;
        final drawPath = Path();
        final firstCenter = _squareCenter(path.first, cellSize);
        drawPath.moveTo(firstCenter.dx, firstCenter.dy);
        for (int i = 1; i < path.length; i++) {
          final nextCenter = _squareCenter(path[i], cellSize);
          drawPath.lineTo(nextCenter.dx, nextCenter.dy);
        }
        canvas.drawPath(drawPath, pathPaint);
      }
    }

    // 6. Valid destination indicators
    for (final dest in validDestinations) {
      final center = _squareCenter(dest, cellSize);
      final isCapture = captureDestinations.contains(dest);

      if (isCapture) {
        // Vibrant pulsing-style target ring for capture landings
        canvas.drawCircle(
          center,
          cellSize * 0.34,
          Paint()..color = palette.captureTarget.withValues(alpha: 0.26),
        );
        canvas.drawCircle(
          center,
          cellSize * 0.28,
          Paint()
            ..color = palette.captureTarget
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, cellSize * 0.09),
        );
        canvas.drawCircle(
          center,
          cellSize * 0.11,
          Paint()..color = palette.captureTarget,
        );
      } else {
        // Clean glowing dot for quiet legal moves
        canvas.drawCircle(
          center,
          cellSize * 0.24,
          Paint()..color = palette.validMoveDot.withValues(alpha: 0.26),
        );
        canvas.drawCircle(
          center,
          cellSize * 0.14,
          Paint()..color = palette.validMoveDot,
        );
      }
    }

    // 7. Optional coordinate labels around frame (A-L, 1-12)
    if (showCoordinates) {
      _drawCoordinates(canvas, size, cellSize);
    }
  }

  Rect _squareRect(BoardPosition pos, double cellSize) {
    final visualRow = flipBoard ? board.size - 1 - pos.row : pos.row;
    final visualCol = flipBoard ? board.size - 1 - pos.col : pos.col;
    return Rect.fromLTWH(
      framePadding + visualCol * cellSize,
      framePadding + visualRow * cellSize,
      cellSize,
      cellSize,
    );
  }

  Offset _squareCenter(BoardPosition pos, double cellSize) {
    final visualRow = flipBoard ? board.size - 1 - pos.row : pos.row;
    final visualCol = flipBoard ? board.size - 1 - pos.col : pos.col;
    return Offset(
      framePadding + (visualCol + 0.5) * cellSize,
      framePadding + (visualRow + 0.5) * cellSize,
    );
  }

  void _drawCoordinates(Canvas canvas, Size size, double cellSize) {
    final fontSize = (framePadding * 0.52).clamp(7.5, 11.0);
    final style = TextStyle(
      color: palette.coordinateText.withValues(alpha: 0.85),
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
    );

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    // Column labels along bottom frame (A-L normally, L-A when flipped)
    for (int c = 0; c < board.size; c++) {
      final boardCol = flipBoard ? board.size - 1 - c : c;
      final letter = String.fromCharCode('A'.codeUnitAt(0) + boardCol);
      textPainter.text = TextSpan(text: letter, style: style);
      textPainter.layout();
      final x = framePadding + (c + 0.5) * cellSize - textPainter.width / 2;
      final bottomY = size.height - framePadding / 2 - textPainter.height / 2;
      textPainter.paint(canvas, Offset(x, bottomY));
    }

    // Row numbers along left frame (12->1 normally, 1->12 when flipped)
    for (int r = 0; r < board.size; r++) {
      final boardRow = flipBoard ? board.size - 1 - r : r;
      final number = '${board.size - boardRow}';
      textPainter.text = TextSpan(text: number, style: style);
      textPainter.layout();
      final x = framePadding / 2 - textPainter.width / 2;
      final y = framePadding + (r + 0.5) * cellSize - textPainter.height / 2;
      textPainter.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(covariant _DaamBoardPainter oldDelegate) {
    return oldDelegate.board != board ||
        oldDelegate.palette != palette ||
        oldDelegate.selectedPosition != selectedPosition ||
        oldDelegate.validDestinations != validDestinations ||
        oldDelegate.captureDestinations != captureDestinations ||
        oldDelegate.previewPaths != previewPaths ||
        oldDelegate.forcedCaptureOrigins != forcedCaptureOrigins ||
        oldDelegate.lastMove != lastMove ||
        oldDelegate.showCoordinates != showCoordinates ||
        oldDelegate.flipBoard != flipBoard;
  }
}
