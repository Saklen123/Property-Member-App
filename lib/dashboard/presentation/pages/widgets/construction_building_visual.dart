import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../data/construction_repository.dart';

class ConstructionBuildingVisual extends StatelessWidget {
  const ConstructionBuildingVisual({
    super.key,
    required this.blocks,
    required this.floors,
    required this.selectedBlockId,
  });

  final List<ConstructionBlock> blocks;
  final List<ConstructionFloor> floors;
  final String? selectedBlockId;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 330,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4FAFC), Color(0xFFC9EDF8), Color(0xFF76CEE5)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BuildingPainter(
                blocks: blocks,
                floors: floors,
                selectedBlockId: selectedBlockId,
              ),
            ),
          ),
          const Positioned(
            top: 18,
            right: 16,
            child: _ConstructionLegend(),
          ),
          if (blocks.isEmpty)
            const Center(
              child: Text(
                'No construction wings available',
                style: TextStyle(
                  color: AppColors.grey,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ConstructionLegend extends StatelessWidget {
  const _ConstructionLegend();

  @override
  Widget build(BuildContext context) {
    const entries = [
      (label: 'Completed', color: Color(0xFF159447)),
      (label: 'Under construction', color: Color(0xFFEF7900)),
      (label: 'Pending', color: Color(0xFFE50046)),
      (label: 'Refuge', color: Color(0xFF929292)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: entry.color,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox(width: 11, height: 11),
                ),
                const SizedBox(width: 7),
                Text(
                  entry.label,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BuildingPainter extends CustomPainter {
  const _BuildingPainter({
    required this.blocks,
    required this.floors,
    required this.selectedBlockId,
  });

  final List<ConstructionBlock> blocks;
  final List<ConstructionFloor> floors;
  final String? selectedBlockId;

  @override
  void paint(Canvas canvas, Size size) {
    final visibleBlocks = blocks.take(3).toList();
    if (visibleBlocks.isEmpty) return;

    final platformY = size.height * 0.79;
    _drawPlatform(canvas, size, platformY);

    final positions = switch (visibleBlocks.length) {
      1 => [(size.width * 0.22, platformY)],
      2 => [
          (size.width * 0.09, platformY),
          (size.width * 0.45, platformY - size.height * 0.12),
        ],
      _ => [
          (size.width * 0.015, platformY),
          (size.width * 0.285, platformY - size.height * 0.14),
          (size.width * 0.555, platformY),
        ],
    };

    final towers = <({ConstructionBlock block, double x, double baseY})>[];
    for (var index = 0; index < visibleBlocks.length; index++) {
      towers.add((
        block: visibleBlocks[index],
        x: positions[index].$1,
        baseY: positions[index].$2,
      ));
    }
    towers.sort((first, second) => first.baseY.compareTo(second.baseY));

    final width = size.width * (visibleBlocks.length == 1 ? 0.56 : 0.43);
    for (final tower in towers) {
      final block = tower.block;
      final blockFloors = floors
          .where((floor) => floor.blockId == block.id)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      _drawTower(
        canvas,
        block: block,
        blockFloors: blockFloors,
        x: tower.x,
        baseY: tower.baseY,
        width: width,
        isSelected: block.id == selectedBlockId,
      );
    }
  }

  void _drawPlatform(Canvas canvas, Size size, double y) {
    final width = size.width * 0.92;
    final x = size.width * 0.04;
    final depth = size.width * 0.12;
    const thickness = 10.0;
    final front = Path()
      ..moveTo(x, y)
      ..lineTo(x + width / 2, y + depth / 2)
      ..lineTo(x + width / 2, y + depth / 2 + thickness)
      ..lineTo(x, y + thickness)
      ..close();
    final side = Path()
      ..moveTo(x + width / 2, y + depth / 2)
      ..lineTo(x + width, y)
      ..lineTo(x + width, y + thickness)
      ..lineTo(x + width / 2, y + depth / 2 + thickness)
      ..close();

    canvas
      ..drawPath(front, Paint()..color = const Color(0xFFB9C1C3))
      ..drawPath(side, Paint()..color = const Color(0xFF929A9D))
      ..drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + width / 2, y - depth / 2)
          ..lineTo(x + width, y)
          ..lineTo(x + width / 2, y + depth / 2)
          ..close(),
        Paint()..color = const Color(0xFFE9EEEE),
      );
  }

  void _drawTower(
    Canvas canvas, {
    required ConstructionBlock block,
    required List<ConstructionFloor> blockFloors,
    required double x,
    required double baseY,
    required double width,
    required bool isSelected,
  }) {
    final depth = width * 0.38;
    final floorHeight = width * 0.14;
    final floorsToDraw = blockFloors.isEmpty
        ? List<ConstructionFloor?>.filled(4, null)
        : blockFloors.take(6).map<ConstructionFloor?>((floor) => floor).toList()
      ..sort((a, b) => (a?.sortOrder ?? 0).compareTo(b?.sortOrder ?? 0));
    final numberOfFloors = math.max(3, floorsToDraw.length).toInt();

    for (var index = 0; index < numberOfFloors; index++) {
      final floor = index < floorsToDraw.length ? floorsToDraw[index] : null;
      final color = floor?.isRefuge == true
          ? const Color(0xFF929292)
          : _statusColor(floor?.status ?? block.status);
      final topY = baseY - (index + 1) * floorHeight;
      _drawFloor(
        canvas,
        x: x,
        y: topY,
        width: width,
        depth: depth,
        height: floorHeight,
        color: color,
        isSelected: isSelected,
      );
    }

    final roofTop = baseY - numberOfFloors * floorHeight;
    final topFloor = floorsToDraw.isEmpty ? null : floorsToDraw.last;
    final roofColor = topFloor?.isRefuge == true
        ? const Color(0xFF929292)
        : _statusColor(topFloor?.status ?? block.status);
    _drawRoof(
      canvas,
      x: x,
      y: roofTop,
      width: width,
      depth: depth,
      color: roofColor,
      isSelected: isSelected,
    );

    final topY = roofTop - depth * 0.22;
    final namePainter = TextPainter(
      text: TextSpan(
        text: block.displayName,
        style: const TextStyle(
          color: AppColors.black,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: width + depth);
    namePainter.paint(
      canvas,
      Offset(x + width / 2 - namePainter.width / 2, topY - 15),
    );
  }

  void _drawFloor(
    Canvas canvas, {
    required double x,
    required double y,
    required double width,
    required double depth,
    required double height,
    required Color color,
    required bool isSelected,
  }) {
    final leftTop = Offset(x, y);
    final frontTop = Offset(x + width / 2, y + depth / 2);
    final rightTop = Offset(x + width, y);
    final backTop = Offset(x + width / 2, y - depth / 2);
    final leftBottom = Offset(x, y + height);
    final frontBottom = Offset(x + width / 2, y + depth / 2 + height);
    final rightBottom = Offset(x + width, y + height);
    final front = Path()
      ..moveTo(leftTop.dx, leftTop.dy)
      ..lineTo(frontTop.dx, frontTop.dy)
      ..lineTo(frontBottom.dx, frontBottom.dy)
      ..lineTo(leftBottom.dx, leftBottom.dy)
      ..close();
    final side = Path()
      ..moveTo(frontTop.dx, frontTop.dy)
      ..lineTo(rightTop.dx, rightTop.dy)
      ..lineTo(rightBottom.dx, rightBottom.dy)
      ..lineTo(frontBottom.dx, frontBottom.dy)
      ..close();
    final roof = Path()
      ..moveTo(leftTop.dx, leftTop.dy)
      ..lineTo(backTop.dx, backTop.dy)
      ..lineTo(rightTop.dx, rightTop.dy)
      ..lineTo(frontTop.dx, frontTop.dy)
      ..close();

    final frontColor = Color.lerp(color, Colors.white, 0.1)!;
    final sideColor = Color.lerp(color, Colors.black, 0.2)!;
    final outline = Paint()
      ..color = isSelected ? AppColors.accent : const Color(0xFF8A8782)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSelected ? 1.7 : 0.8;

    canvas
      ..drawPath(front, Paint()..color = frontColor)
      ..drawPath(side, Paint()..color = sideColor)
      ..drawPath(roof, Paint()..color = Color.lerp(color, Colors.white, 0.28)!)
      ..drawPath(front, outline)
      ..drawPath(side, outline)
      ..drawPath(roof, outline);

    final windowColor = switch (color) {
      const Color(0xFF159447) => const Color(0xFF67D5E4),
      const Color(0xFFEF7900) => const Color(0xFFE4E6E4),
      const Color(0xFFE50046) => const Color(0xFFFFD6E1),
      _ => const Color(0xFF8DD9E7),
    };
    _drawWindowGrid(
      canvas,
      topLeft: leftTop,
      topRight: frontTop,
      bottomRight: frontBottom,
      bottomLeft: leftBottom,
      color: windowColor,
      columns: 5,
      rows: 1,
    );
    _drawWindowGrid(
      canvas,
      topLeft: frontTop,
      topRight: rightTop,
      bottomRight: rightBottom,
      bottomLeft: frontBottom,
      color: windowColor,
      columns: 4,
      rows: 1,
    );
  }

  void _drawWindowGrid(
    Canvas canvas, {
    required Offset topLeft,
    required Offset topRight,
    required Offset bottomRight,
    required Offset bottomLeft,
    required Color color,
    required int columns,
    required int rows,
  }) {
    final windowPaint = Paint()..color = color;
    final borderPaint = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    for (var row = 0; row < rows; row++) {
      final topFraction = 0.17 + row * 0.58 / rows;
      final bottomFraction = 0.17 + (row + 1) * 0.58 / rows;
      for (var column = 0; column < columns; column++) {
        final leftFraction = (column + 0.18) / columns;
        final rightFraction = (column + 0.82) / columns;
        final topEdge = Offset.lerp(topLeft, topRight, leftFraction)!;
        final bottomEdge = Offset.lerp(bottomLeft, bottomRight, leftFraction)!;
        final topRightEdge = Offset.lerp(topLeft, topRight, rightFraction)!;
        final bottomRightEdge =
            Offset.lerp(bottomLeft, bottomRight, rightFraction)!;
        final path = Path()
          ..moveTo(
            Offset.lerp(topEdge, bottomEdge, topFraction)!.dx,
            Offset.lerp(topEdge, bottomEdge, topFraction)!.dy,
          )
          ..lineTo(
            Offset.lerp(topRightEdge, bottomRightEdge, topFraction)!.dx,
            Offset.lerp(topRightEdge, bottomRightEdge, topFraction)!.dy,
          )
          ..lineTo(
            Offset.lerp(topRightEdge, bottomRightEdge, bottomFraction)!.dx,
            Offset.lerp(topRightEdge, bottomRightEdge, bottomFraction)!.dy,
          )
          ..lineTo(
            Offset.lerp(topEdge, bottomEdge, bottomFraction)!.dx,
            Offset.lerp(topEdge, bottomEdge, bottomFraction)!.dy,
          )
          ..close();
        canvas
          ..drawPath(path, windowPaint)
          ..drawPath(path, borderPaint);
      }
    }
  }

  void _drawRoof(
    Canvas canvas, {
    required double x,
    required double y,
    required double width,
    required double depth,
    required Color color,
    required bool isSelected,
  }) {
    final thickness = math.max(4, width * 0.025).toDouble();
    final left = Offset(x, y);
    final front = Offset(x + width / 2, y + depth / 2);
    final right = Offset(x + width, y);
    final back = Offset(x + width / 2, y - depth / 2);
    final frontBottom = Offset(front.dx, front.dy + thickness);
    final rightBottom = Offset(right.dx, right.dy + thickness);
    final leftBottom = Offset(left.dx, left.dy + thickness);

    final frontFace = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(front.dx, front.dy)
      ..lineTo(frontBottom.dx, frontBottom.dy)
      ..lineTo(leftBottom.dx, leftBottom.dy)
      ..close();
    final sideFace = Path()
      ..moveTo(front.dx, front.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(rightBottom.dx, rightBottom.dy)
      ..lineTo(frontBottom.dx, frontBottom.dy)
      ..close();
    final topFace = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(back.dx, back.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(front.dx, front.dy)
      ..close();
    final outline = Paint()
      ..color = isSelected ? AppColors.accent : const Color(0xFF77736F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSelected ? 1.7 : 0.8;

    canvas
      ..drawPath(
        frontFace,
        Paint()..color = Color.lerp(color, Colors.black, 0.12)!,
      )
      ..drawPath(
        sideFace,
        Paint()..color = Color.lerp(color, Colors.black, 0.28)!,
      )
      ..drawPath(
        topFace,
        Paint()..color = Color.lerp(color, Colors.white, 0.28)!,
      )
      ..drawPath(frontFace, outline)
      ..drawPath(sideFace, outline)
      ..drawPath(topFace, outline);
  }

  Color _statusColor(ConstructionStatus status) => switch (status) {
        ConstructionStatus.completed => const Color(0xFF159447),
        ConstructionStatus.underConstruction => const Color(0xFFEF7900),
        ConstructionStatus.pending => const Color(0xFFE50046),
        ConstructionStatus.structure => const Color(0xFF25A9D0),
      };

  @override
  bool shouldRepaint(covariant _BuildingPainter oldDelegate) =>
      oldDelegate.blocks != blocks ||
      oldDelegate.floors != floors ||
      oldDelegate.selectedBlockId != selectedBlockId;
}
