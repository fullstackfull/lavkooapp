import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';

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
    this.shares = const [],
  });

  final int columns;
  final double gap;
  final List<Widget> children;
  final CrossAxisAlignment alignment;

  /// Whether what stands in one row is made as high as the highest of it. What it holds must be
  /// able to say how high it is before it is laid out.
  final bool isLevel;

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
    final row = Row(
      crossAxisAlignment: isLevel ? CrossAxisAlignment.stretch : alignment,
      children: [
        for (var place = 0; place < columns; place++) ...[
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
