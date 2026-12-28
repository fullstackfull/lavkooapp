import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:html/parser.dart' as htmlparser;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:syriapharmacy/common/page/lavkoo_call_or_write.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/garden_gate.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Who the shop is: its gate stands open, and behind it follow its own words, what it wants, what it holds to, how it differs, and where it
/// is found.
class HtmlAboutUsWidget extends StatelessWidget {
  final String htmlString;
  final String title;

  const HtmlAboutUsWidget({
    super.key,
    required this.htmlString,
    required this.title,
  });

  static const double _edge = 20;

  bool get _saysSomething =>
      (htmlparser.parse(htmlString).body?.text ?? htmlString).trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final shop =
        Provider.of<SplashController>(context, listen: false).configModel;
    final palette = LavkooLook.of(context).palette;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooStage(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.only(top: 26),
        label: shop?.companyName ?? AppConstants.appName,
        child: const Column(children: [
          LavkooBrand(height: 52, onDark: true),
          SizedBox(height: 10),
          GardenGate(opening: 1),
        ]),
      ),
      if (_saysSomething)
        Padding(
          padding: const EdgeInsets.fromLTRB(_edge, 24, _edge, 0),
          child: HtmlWidget(
            htmlString,
            onTapUrl: (url) =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            textStyle: textRegular.copyWith(
                fontSize: 16.5, height: 1.8, color: palette.text),
          ),
        ),
      const _Said(title: 'about_mission', words: 'about_mission_words'),
      const _Said(title: 'about_vision', words: 'about_vision_words'),
      const _Values(),
      const _Beside(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 34, 16, 24),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Name(getTranslated('contact_us', context)!),
          const SizedBox(height: 14),
          LavkooCallOrWrite(
              telephone: shop?.companyPhone, email: shop?.companyEmail),
          const SizedBox(height: 6),
          LavkooRow(
              icon: Icons.language_rounded,
              title: getTranslated('about_website', context)!,
              subtitle: Uri.parse(AppConstants.baseUrl).host,
              onTap: () => launchUrl(Uri.parse(AppConstants.baseUrl))),
        ]),
      ),
    ]);
  }
}

/// The name of a part of the page.
class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(name,
            style: textBold.copyWith(
                fontSize: 16, color: LavkooLook.of(context).garden.sandText)),
      );
}

/// What the shop wants, in letters as large as it means it.
class _Said extends StatelessWidget {
  const _Said({required this.title, required this.words});

  final String title;
  final String words;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            HtmlAboutUsWidget._edge, 32, HtmlAboutUsWidget._edge, 0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Name(getTranslated(title, context)!),
          const SizedBox(height: 6),
          Text(getTranslated(words, context)!,
              style: tajawalHeavy.copyWith(
                  fontSize: 21,
                  height: 1.6,
                  color: LavkooLook.of(context).palette.text)),
        ]),
      );
}

/// What the shop holds to, each on an object of its own.
class _Values extends StatelessWidget {
  const _Values();

  static const List<(LavkooScene, String)> _held = [
    (LavkooScene.star, 'about_value_quality'),
    (LavkooScene.rings, 'about_value_trust'),
    (LavkooScene.lock, 'about_value_privacy'),
    (LavkooScene.van, 'about_value_speed'),
    (LavkooScene.heart, 'about_value_customer'),
  ];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 38),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: HtmlAboutUsWidget._edge),
            child: _Name(getTranslated('about_values', context)!),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (object, name) in _held)
                SizedBox(
                  width: 108,
                  child: Column(children: [
                    LavkooMedal(
                        size: 88,
                        child: Center(
                            child:
                                LavkooStill(object, size: 60, hasHalo: false))),
                    const SizedBox(height: 10),
                    Text(getTranslated(name, context)!,
                        textAlign: TextAlign.center,
                        style: tajawalHeavy.copyWith(
                            fontSize: 15,
                            height: 1.35,
                            color: LavkooLook.of(context).palette.text)),
                  ]),
                ),
            ]),
          ),
        ]),
      );
}

/// The shop beside others: its own column stands forward with a light on it.
class _Beside extends StatelessWidget {
  const _Beside();

  static const List<String> _measured = [
    'genuine',
    'support',
    'ease',
    'delivery',
  ];

  static const double _ours = .56;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Name(getTranslated('about_why_us', context)!),
        const SizedBox(height: 14),
        Stack(children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: (MediaQuery.sizeOf(context).width - 32) * _ours,
            child: DecoratedBox(
              decoration: PaneDecoration.of(look,
                  kind: PaneKind.solid,
                  isUnderLamp: true,
                  outline: RoundOutline(look.cardCorners)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              _pair(context, 'about_ours', 'about_others', isHead: true),
              for (final what in _measured)
                _pair(context, 'about_ours_$what', 'about_others_$what'),
            ]),
          ),
        ]),
      ]),
    );
  }

  Widget _pair(BuildContext context, String ours, String theirs,
      {bool isHead = false}) {
    final palette = LavkooLook.of(context).palette;

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        flex: (_ours * 100).round(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
          child: Text(getTranslated(ours, context)!,
              style: (isHead ? tajawalBlack : textBold).copyWith(
                  fontSize: isHead ? 18 : 15,
                  height: 1.5,
                  color: palette.text)),
        ),
      ),
      Expanded(
        flex: ((1 - _ours) * 100).round(),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 8, 11),
          child: Text(getTranslated(theirs, context)!,
              style: (isHead ? textBold : textRegular).copyWith(
                  fontSize: isHead ? 16 : 14.5,
                  height: 1.55,
                  color: palette.mutedText)),
        ),
      ),
    ]);
  }
}
