import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A word that rises over a page and goes by itself: what was done, what was not, and why.
class CustomToast extends StatelessWidget {
  const CustomToast(
      {super.key, required this.text, required this.sanckBarType});

  final String text;
  final SnackBarType sanckBarType;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final (icon, ink, ground) = switch (sanckBarType) {
      SnackBarType.success => (
          Icons.check_rounded,
          look.palette.success,
          garden.goodFill
        ),
      SnackBarType.warning => (
          Icons.priority_high_rounded,
          look.palette.warning,
          garden.warningFill
        ),
      SnackBarType.error => (
          Icons.close_rounded,
          look.palette.error,
          garden.backFill
        ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: Semantics(
          liveRegion: true,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsetsDirectional.fromSTEB(9, 9, 20, 9),
            decoration: PaneDecoration.of(look,
                kind: PaneKind.solid,
                outline: RoundOutline.all(look.shape.radiusCard == 0 ? 0 : 27)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 36,
                height: 36,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: ground),
                child: Icon(icon, size: 20, color: ink),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(text,
                    maxLines: 3,
                    style: textBold.copyWith(
                        fontSize: 14, height: 1.45, color: look.palette.text)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
