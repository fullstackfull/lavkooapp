import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/return_told.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_image_selection_widget.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Asks the platform to look again at a request the shop refused or did not answer: once, with a word and pictures. Goes back with true when it was taken.
class SecondLookWidget extends StatefulWidget {
  const SecondLookWidget(
      {super.key, required this.refundId, required this.look});

  final int refundId;
  final SecondLook look;

  @override
  State<SecondLookWidget> createState() => _SecondLookWidgetState();
}

class _SecondLookWidgetState extends State<SecondLookWidget> {
  final _word = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  Future<void> _send(RefundController refunds) async {
    if (refunds.isLoading || !(_form.currentState?.validate() ?? false)) return;
    final refusal =
        await refunds.askForASecondLook(widget.refundId, _word.text.trim());
    if (!mounted) return;
    if (refusal == null) {
      Navigator.pop(context, true);
    } else {
      showCustomSnackBarWidget(refusal, context,
          snackBarType: SnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final refunds = context.watch<RefundController>();

    return LavkooPage(
      title: getTranslated('ask_the_platform_to_look', context)!,
      subtitle: getTranslated(
          widget.look.isAgainstSilence
              ? 'the_shop_did_not_answer_you'
              : 'you_can_ask_once',
          context),
      keepsKeyboardOver: true,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: refunds.isLoading,
            buttonText: getTranslated('send_request', context),
            onTap: () => _send(refunds)),
      ),
      slivers: [
        SliverList.list(children: [
          LavkooHeading(getTranslated('what_should_we_know', context)!),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Form(
              key: _form,
              child: CustomTextFieldWidget(
                  maxLines: 5,
                  controller: _word,
                  inputType: TextInputType.multiline,
                  inputAction: TextInputAction.newline,
                  hintText: getTranslated('write_your_side_of_it', context),
                  validator: (written) => ValidateCheck.validateEmptyText(
                      written?.trim(), 'write_your_side_of_it')),
            ),
          ),
          const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: RefundImageSelectionWidget()),
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: MediaGuidanceWidget(of: 'refund_photo')),
        ]),
      ],
    );
  }
}
