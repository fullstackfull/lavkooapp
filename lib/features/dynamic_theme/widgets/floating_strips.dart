import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';

/// The strips of a page that lie over its foot, above whatever bar the screen has there.
///
/// To be put in the [Stack] of what scrolls on a screen, which ends above the bar a product is
/// bought from, or says by its padding how far that reaches: such a bar is never covered.
class FloatingStrips extends StatelessWidget {
  const FloatingStrips({super.key, required this.sections, this.height});

  /// Everything on the page; what does not float is left to it.
  final List<ThemeSectionSchema> sections;

  /// Told how high they stand, for what the screen itself keeps at its foot.
  final ValueNotifier<double>? height;

  /// Between them and the edge of the screen, or the bar at its foot.
  static const double air = 12;

  @override
  Widget build(BuildContext context) {
    final floating = sections.where((section) => section.floats).toList();
    if (floating.isEmpty) return const SizedBox.shrink();
    final registry = context.read<SectionRendererRegistry>();

    return PositionedDirectional(
      start: air,
      end: air,
      bottom: MediaQuery.paddingOf(context).bottom + air,
      child: _Measured(
        height: height,
        child: ThemeStyle(
          fallback: Theme.of(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final section in floating)
                SectionBoundary(
                    key: ValueKey(section.uuid),
                    section: section,
                    registry: registry),
            ],
          ),
        ),
      ),
    );
  }
}

class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.height, required super.child});

  final ValueNotifier<double>? height;

  @override
  _RenderMeasured createRenderObject(BuildContext context) =>
      _RenderMeasured(height);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasured box) =>
      box.height = height;
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this.height);

  ValueNotifier<double>? height;

  void _tell(double measured) =>
      // After the frame: whoever listens is drawn again, which a layout may not ask for.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        height?.value = attached ? measured : 0;
      });

  @override
  void performLayout() {
    super.performLayout();
    if (height?.value != size.height) _tell(size.height);
  }

  @override
  void detach() {
    super.detach();
    _tell(0);
  }
}
