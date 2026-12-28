import 'package:flutter/material.dart';

/// The columns of the comparison. The products, their names and every line about them stand in the same ones.
class SideBySide extends StatelessWidget {
  const SideBySide(this.columns,
      {super.key,
      this.edge = outside + inside,
      this.alignment = CrossAxisAlignment.end});

  final List<Widget> columns;

  /// What is left free on either side.
  final double edge;
  final CrossAxisAlignment alignment;

  /// From the edge of the page to the stage, and from the edge of the stage to the first product.
  static const double outside = 16;
  static const double inside = 12;
  static const double _between = 10;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: edge),
        child: Row(crossAxisAlignment: alignment, children: [
          for (final (at, column) in columns.indexed) ...[
            if (at > 0) const SizedBox(width: _between),
            Expanded(child: column),
          ],
        ]),
      );
}
