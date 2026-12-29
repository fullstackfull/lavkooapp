import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// A section on a night stage of its own: an object of the house stands in the light, the words
/// beside it, and under both what they are about, such as the time that is left.
class SceneStage extends StatelessWidget {
  const SceneStage({
    super.key,
    required this.scene,
    required this.words,
    this.below = _nothing,
    this.size = 104,
    this.side = SectionSide.start,
  });

  final LavkooScene scene;

  /// Built on the stage, so that they find its colours.
  final List<Widget> Function(BuildContext context) words;
  final List<Widget> Function(BuildContext context) below;
  final double size;

  /// Where the words stand. The object stands across from them, or over them in the middle.
  final SectionSide side;

  static const double _air = 20;

  static List<Widget> _nothing(BuildContext context) => const [];

  @override
  Widget build(BuildContext context) => LavkooPane(
        kind: PaneKind.stage,
        padding: EdgeInsets.zero,
        outline: RoundOutline(SectionEdge.of(context, 1) == 0
            ? BorderRadius.zero
            : LavkooLook.of(context).stageCorners),
        child: SectionNight(
          child: Stack(children: [
            Positioned.fill(
              child: LavkooStageLight(
                light: switch (side) {
                  SectionSide.start =>
                    const StageLight(at: .84, floor: .56, spread: .5),
                  SectionSide.center => const StageLight(floor: .42),
                  SectionSide.end =>
                    const StageLight(at: .16, floor: .56, spread: .5),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(_air),
              child: Builder(
                builder: (context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _head(context),
                    ...below(context),
                  ],
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _head(BuildContext context) {
    final object = LavkooStill(scene, size: size);
    final said =
        Column(crossAxisAlignment: side.cross, children: words(context));

    return switch (side) {
      SectionSide.start => Row(children: [
          Expanded(child: said),
          const SizedBox(width: 12),
          object,
        ]),
      SectionSide.center =>
        Column(children: [object, const SizedBox(height: 8), said]),
      SectionSide.end => Row(children: [
          object,
          const SizedBox(width: 12),
          Expanded(child: said),
        ]),
    };
  }
}
