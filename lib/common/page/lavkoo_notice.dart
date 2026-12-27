import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A page that stands in place of the whole shop and says why.
class LavkooNotice extends StatelessWidget {
  const LavkooNotice({
    super.key,
    required this.picture,
    required this.title,
    required this.note,
    this.children = const [],
  });

  final String picture;
  final String title;
  final String note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: LavkooGround(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: LavkooBrand(height: 52, onDark: look.isDark)),
                    const SizedBox(height: 44),
                    Center(
                      child: LavkooHalo(
                        size: 200,
                        child: ExcludeSemantics(
                            child: Image.asset(picture, height: 200)),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: tajawalBlack.copyWith(
                            fontSize: 26, height: 1.35, color: palette.text)),
                    const SizedBox(height: 10),
                    Text(note,
                        textAlign: TextAlign.center,
                        style: textRegular.copyWith(
                            fontSize: 15.5,
                            height: 1.7,
                            color: palette.mutedText)),
                    const SizedBox(height: 28),
                    ...children,
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
