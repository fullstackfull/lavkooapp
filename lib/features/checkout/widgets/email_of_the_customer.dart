import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/email_asked.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The e-mail address a market asks for before one pays. An address on record is read here; any other is written, and sent with the payment.
class EmailOfTheCustomer extends StatelessWidget {
  const EmailOfTheCustomer(this.asked, {super.key, required this.way});

  final EmailAsked? asked;

  /// The key of the way that is chosen.
  final String? way;

  @override
  Widget build(BuildContext context) {
    final EmailAsked? asked = this.asked;
    if (asked == null || !asked.isFor(way)) return const SizedBox.shrink();

    final CheckoutController checkout = context.watch<CheckoutController>();
    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context) ?? key;
    final TextStyle quiet = textRegular.copyWith(
        fontSize: 13, height: 1.6, color: palette.mutedText);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: asked.known == null
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CustomTextFieldWidget(
                controller: checkout.emailController,
                labelText: words('your_email_address'),
                hintText: 'name@example.com',
                icon: Icons.mail_outline_rounded,
                inputType: TextInputType.emailAddress,
                inputAction: TextInputAction.done,
                required: true,
                onChanged: (_) => checkout.forgetTheFaultOfTheEmail(),
              ),
              const SizedBox(height: 6),
              Semantics(
                liveRegion: checkout.emailFault != null,
                child: Text(
                    words(checkout.emailFault ??
                        'we_send_you_the_receipt_and_what_becomes_of_the_payment'),
                    style: checkout.emailFault == null
                        ? quiet
                        : textMedium.copyWith(
                            fontSize: 14, height: 1.6, color: palette.warning)),
              ),
            ])
          : Text(
              '${words('we_write_to_you_about_this_payment_at')} ${inOnePiece(asked.known!)}',
              style: quiet),
    );
  }
}
