import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The settings' row where a shopper says how much the app may move. Only a look asks: a classic
/// theme has one way of moving. The phone's own "reduce motion" is above whatever is chosen here.
class MotionSettingsEntry extends StatelessWidget {
  const MotionSettingsEntry({super.key});

  static String nameOf(BuildContext context, String? level) =>
      getTranslated('motion_${level ?? 'as_theme'}', context) ?? '';

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.maybeOf(context);
    final motion = context.watch<ExperienceController?>();
    if (look == null || motion == null) return const SizedBox.shrink();

    return ListTile(
      leading: Icon(Icons.motion_photos_on_outlined, color: look.palette.text),
      title: Text(getTranslated('motion_setting', context) ?? '',
          style: titilliumRegular.copyWith(fontSize: 16)),
      subtitle: Text(nameOf(context, motion.motionLevel),
          style: textRegular.copyWith(color: look.palette.mutedText)),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _Levels(),
      ),
    );
  }
}

class _Levels extends StatelessWidget {
  const _Levels();

  @override
  Widget build(BuildContext context) {
    final motion = context.watch<ExperienceController?>()!;

    return SafeArea(
      child: RadioGroup<String?>(
        groupValue: motion.motionLevel,
        onChanged: motion.chooseMotion,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(getTranslated('motion_setting', context) ?? '',
              style: textBold.copyWith(fontSize: 16)),
          const SizedBox(height: 6),
          for (final level in [null, ...ExperienceController.levels])
            RadioListTile<String?>(
              value: level,
              title: Text(MotionSettingsEntry.nameOf(context, level)),
            ),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }
}
