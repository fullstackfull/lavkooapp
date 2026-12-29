import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';

/// Things laid [columns] across, each as high as it needs, a row under a row.
///
/// Each comes into place after the one before it, where the section has parts that do.
class SectionColumns extends StatelessWidget {
  const SectionColumns({
    super.key,
    required this.columns,
    required this.gap,
    required this.children,
    this.alignment = CrossAxisAlignment.start,
    this.isLevel = false,
    this.isFull = false,
    this.shares = const [],
  });

  final int columns;
  final double gap;
  final List<Widget> children;
  final CrossAxisAlignment alignment;

  /// Whether what stands in one row is made as high as the highest of it. What it holds must be
  /// able to say how high it is before it is laid out.
  final bool isLevel;

  /// Whether what is left for the last row shares its whole width, and leaves no hole at its end.
  final bool isFull;

  /// How much of a row's width each column takes beside the others, or nothing where they are
  /// alike.
  final List<int> shares;

  /// How wide one of [columns] is on [room] to stand in.
  static double widthOf(double room, int columns, double gap) =>
      (room - gap * (columns - 1)) / columns;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var first = 0; first < children.length; first += columns) ...[
            if (first > 0) SizedBox(height: gap),
            _row(first),
          ],
        ],
      );

  Widget _row(int first) {
    final places =
        isFull ? math.min(columns, children.length - first) : columns;
    final row = Row(
      crossAxisAlignment: isLevel ? CrossAxisAlignment.stretch : alignment,
      children: [
        for (var place = 0; place < places; place++) ...[
          if (place > 0) SizedBox(width: gap),
          Expanded(
            flex: shares.isEmpty ? 1 : shares[place],
            child: first + place < children.length
                ? SectionPart(
                    index: first + place, child: children[first + place])
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );

    return isLevel ? IntrinsicHeight(child: row) : row;
  }
}

/// Things in one row that is swiped, [inView] of them seen at once and all as high as the highest.
class SectionRail extends StatelessWidget {
  const SectionRail({
    super.key,
    required this.inView,
    required this.gap,
    required this.children,
    this.foot = 0,
  });

  final int inView;
  final double gap;

  /// Room under them for what their shadows need.
  final double foot;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final edge = SectionEdge.of(context);

    return LayoutBuilder(builder: (context, box) {
      final room = box.maxWidth - edge * 2;
      // On a phone the edge of the next one is seen, so that the row is seen to go on.
      final width = MediaQuery.sizeOf(context).width < 768
          ? room * .86 / inView
          : SectionColumns.widthOf(room, inView, gap);

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(edge, 0, edge, foot),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) SizedBox(width: gap),
                SizedBox(
                  width: width,
                  child: SectionPart(index: index, child: child),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}
