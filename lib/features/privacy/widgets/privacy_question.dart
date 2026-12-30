import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/privacy/privacy_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Asks one thing about the customer's own data. The yes and the no are the same button: neither is easier to press, larger or brighter,
/// and nothing is chosen beforehand. Put away without an answer it is none, and the question comes again with the next start.
class PrivacyQuestion extends StatelessWidget {
  const PrivacyQuestion({
    super.key,
    required this.scene,
    required this.title,
    required this.note,
    required this.onAnswer,
  });

  final LavkooScene scene;

  /// Keys of the language files.
  final String title;
  final String note;

  final void Function(bool yes) onAnswer;

  static Future<void> _ask(BuildContext context, PrivacyQuestion question) =>
      showModalBottomSheet<void>(
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        context: context,
        builder: (_) => question,
      );

  /// Whether the app may measure and advertise.
  static Future<void> aboutMeasuring(BuildContext context) => _ask(
      context,
      PrivacyQuestion(
        scene: LavkooScene.lock,
        title: 'privacy_measuring_title',
        note: 'privacy_measuring_note',
        onAnswer: (bool yes) => PrivacyAnswer.measuring(yes: yes),
      ));

  /// Whether offers and news may come as notifications of the app.
  static Future<void> aboutOffersByPush(BuildContext context) => _ask(
      context,
      PrivacyQuestion(
        scene: LavkooScene.megaphone,
        title: 'privacy_push_title',
        note: 'privacy_push_note',
        onAnswer: (bool yes) => PrivacyAnswer.offersByPush(yes: yes),
      ));

  Widget _button(BuildContext context, {required bool yes}) => Expanded(
        child: CustomButton(
          key: ValueKey<String>(yes ? 'privacy_yes' : 'privacy_no'),
          buttonText: getTranslated(yes ? 'yes' : 'no', context),
          onTap: () {
            Navigator.pop(context);
            onAnswer(yes);
          },
        ),
      );

  @override
  Widget build(BuildContext context) => LavkooSheet(
        scene: scene,
        title: getTranslated(title, context),
        note: getTranslated(note, context),
        action: Row(children: [
          _button(context, yes: false),
          const SizedBox(width: 12),
          _button(context, yes: true),
        ]),
      );
}
