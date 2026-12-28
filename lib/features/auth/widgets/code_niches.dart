import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// A code of the shop, one figure to a niche; a niche is lit as soon as its figure stands in it.
class CodeNiches extends StatelessWidget {
  const CodeNiches({super.key, required this.digits, required this.onChanged});

  final int digits;
  final ValueChanged<String> onChanged;

  static const double _air = 8;
  static const double _widest = 52;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(builder: (context, room) {
        final width = ((room.maxWidth - _air * (digits - 1)) / digits)
            .clamp(0.0, _widest);

        return Center(
          child: SizedBox(
            width: width * digits + _air * (digits - 1),
            child: PinCodeTextField(
              appContext: context,
              length: digits,
              onChanged: onChanged,
              beforeTextPaste: (_) => true,
              keyboardType: TextInputType.number,
              animationType: AnimationType.fade,
              animationDuration: LavkooMotion.of(context).duration,
              cursorColor: garden.sandBright,
              backgroundColor: Colors.transparent,
              enableActiveFill: true,
              textStyle: look.figure(28, color: garden.lampInk),
              pinTheme: PinTheme(
                shape: PinCodeFieldShape.box,
                fieldWidth: width,
                fieldHeight: width * 1.28,
                borderWidth: 1.4,
                activeBorderWidth: 1.4,
                selectedBorderWidth: 2,
                inactiveBorderWidth: 1.2,
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(width / 2),
                    bottom: const Radius.circular(10)),
                inactiveColor: garden.strongLine,
                inactiveFillColor: garden.fill,
                selectedColor: garden.sandBright,
                selectedFillColor: garden.strongFill,
                activeColor: garden.sandBright,
                activeFillColor: garden.sandBright,
              ),
            ),
          ),
        );
      }),
    );
  }
}
