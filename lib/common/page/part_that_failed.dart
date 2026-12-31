import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Stands where a part of a page could not be drawn: a small quiet pane with a way to draw it once more. Where there is no room for it,
/// as in the place of an icon, there is nothing.
///
/// It takes nothing from the look of the shop, for that may be what failed.
class PartThatFailed extends StatelessWidget {
  const PartThatFailed({super.key});

  /// The part is built by whatever stands around this pane.
  static void _drawAgain(BuildContext context) =>
      context.visitAncestorElements((Element around) {
        around.markNeedsBuild();
        return around is! ComponentElement;
      });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle words =
        TextStyle(fontSize: 14, height: 1.5, color: colors.onSurfaceVariant);

    return Directionality(
      textDirection: Directionality.maybeOf(context) ?? TextDirection.rtl,
      child: _WhereItFits(
        child: Center(
          heightFactor: 1,
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 6, 4),
            decoration: BoxDecoration(
              color: colors.onSurface.withValues(alpha: .05),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(
                    getTranslated('this_part_did_not_open', context)!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: words,
                  ),
                ),
                TextButton(
                  onPressed: () => _drawAgain(context),
                  child: Text(getTranslated('try_again', context)!,
                      style: words.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Its child, or nothing at all where the place is too small for it.
class _WhereItFits extends SingleChildRenderObjectWidget {
  const _WhereItFits({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWhereItFits();
}

class _RenderWhereItFits extends RenderProxyBox {
  static const Size _least = Size(220, 72);

  bool _fits(BoxConstraints room) =>
      room.maxWidth >= _least.width && room.maxHeight >= _least.height;

  /// Nowhere does a part that failed ask for a width of its own.
  BoxConstraints _within(BoxConstraints room) =>
      room.hasBoundedWidth ? room : room.tighten(width: _least.width);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _fits(constraints)
      ? constraints.constrain(child!.getDryLayout(_within(constraints)))
      : constraints.smallest;

  @override
  void performLayout() {
    if (!_fits(constraints)) {
      child!.layout(BoxConstraints.tight(_least));
      size = constraints.smallest;
      return;
    }
    child!.layout(_within(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_fits(constraints)) super.paint(context, offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      _fits(constraints) && super.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (hasSize && _fits(constraints)) super.visitChildrenForSemantics(visitor);
  }
}
