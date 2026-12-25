import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class CustomToast extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;
  final double borderRadius;
  final EdgeInsets padding;
  final SnackBarType sanckBarType;

  const CustomToast(
      {super.key,
      required this.text,
      this.backgroundColor = const Color(0xFF25282b),
      // sanckBarType == SnackBarType.success ?  Color(0xE608AE61) : sanckBarType == SnackBarType.warning ?  Color(0xE6334257) :  Color(0xE6334257),
      this.textColor = Colors.white,
      this.borderRadius = 30,
      this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      required this.sanckBarType});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final (icon, tint) = switch (sanckBarType) {
      SnackBarType.success => (Icons.check_circle_rounded, palette.success),
      SnackBarType.warning => (Icons.info_rounded, palette.warning),
      SnackBarType.error => (Icons.error_rounded, palette.error),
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
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 18, 12),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: look.innerCorners,
              border: Border.all(color: palette.border),
              boxShadow: look.softShadow(1.4),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 24, color: tint),
              const SizedBox(width: 10),
              Flexible(
                child: Text(text,
                    maxLines: 3,
                    style: textBold.copyWith(
                        fontSize: 14, height: 1.45, color: palette.text)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
