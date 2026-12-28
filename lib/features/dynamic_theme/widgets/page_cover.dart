import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The cover of a page its merchant composed: the picture that stands first on it reaches up to the edge of the glass, behind the round
/// button and the phone's clock.
class PageCover extends StatelessWidget {
  const PageCover({super.key, required this.look, required this.child});

  /// The look of the picture where the header lies over it.
  final LavkooLook look;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final header = LavkooPage.headerOf(context);

    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: 0,
        right: 0,
        top: -header,
        height: header,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                look.isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness: look.brightness,
          ),
          child: const SizedBox.expand(),
        ),
      ),
      LavkooLead(behind: header, covered: header, look: look, child: child),
    ]);
  }
}

/// What a page opens with whose merchant put no picture first: a place of LAVKOO's own with the name of the page in its light, or with the
/// heading its merchant wrote for it.
class NamedPlace extends StatelessWidget {
  const NamedPlace({
    super.key,
    required this.name,
    this.eyebrow,
    this.note,
    this.way,
  });

  final String name;
  final String? eyebrow;
  final String? note;

  /// Where the heading leads, under its words.
  final Widget? way;

  static const double height = 176;
  static const double _apron = 30;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, page) {
          final lead = LavkooLead.of(context)?.behind ?? 0;

          return Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              top: -lead,
              child: ClipPath(
                clipper: const _Apron(_apron),
                child: LavkooDrawnStage(seed: seedOf(name), under: lead),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height + _apron),
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                heightFactor: 1,
                child: Container(
                  width: page.maxWidth * LavkooDrawnStage.wordsBeside,
                  padding: const EdgeInsetsDirectional.only(
                      start: 20, bottom: _apron + 26),
                  child: LavkooNight(child: Builder(builder: _words)),
                ),
              ),
            ),
          ]);
        },
      );

  Widget _words(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow case final eyebrow?)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(eyebrow,
                textDirection: directionOf(eyebrow),
                style:
                    textBold.copyWith(fontSize: 14, color: palette.highlight)),
          ),
        LavkooHeadline(name, size: note == null ? 38 : 32, maxLines: 3),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(note,
                textDirection: directionOf(note),
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.6, color: palette.text)),
          ),
        if (way case final way?) way,
      ],
    );
  }
}

/// The front of a stage: it comes forward in the middle.
class _Apron extends CustomClipper<Path> {
  const _Apron(this.depth);

  final double depth;

  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - depth)
    ..quadraticBezierTo(
        size.width / 2, size.height + depth, 0, size.height - depth)
    ..close();

  @override
  bool shouldReclip(_Apron old) => old.depth != depth;
}
