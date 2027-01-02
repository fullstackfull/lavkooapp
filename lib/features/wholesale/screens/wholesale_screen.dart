import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_repository.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_standing.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where a pharmacy, a salon or a small shop asks for prices of its own, and reads what the shop said to it.
class WholesaleScreen extends StatefulWidget {
  const WholesaleScreen({super.key});

  @override
  State<WholesaleScreen> createState() => _WholesaleScreenState();
}

class _WholesaleScreenState extends State<WholesaleScreen> {
  static const int _longestName = 191;
  static const int _longestNumber = 64;
  static const int _longestNote = 500;

  final GlobalKey<FormState> _form = GlobalKey();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _number = TextEditingController();
  final TextEditingController _note = TextEditingController();

  WholesaleStanding? _standing;
  bool _isRead = false;
  bool _isSending = false;
  String? _refusal;

  bool get _isSignedIn => context.read<AuthController>().isLoggedIn();

  @override
  void initState() {
    super.initState();
    if (_isSignedIn) _read();
  }

  @override
  void dispose() {
    for (final field in [_name, _number, _note]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _read() async {
    final standing = await context.read<WholesaleRepository>().stands();
    if (!mounted) return;
    setState(() {
      _isRead = true;
      _standing = standing ?? _standing;
      if (_name.text.isEmpty) _name.text = standing?.businessName ?? '';
      if (_number.text.isEmpty) _number.text = standing?.businessNumber ?? '';
    });
  }

  Future<void> _ask() async {
    if (_isSending || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _isSending = true;
      _refusal = null;
    });
    final (standing, refusal) = await context.read<WholesaleRepository>().ask(
        businessName: _name.text.trim(),
        businessNumber: _number.text.trim(),
        note: _note.text.trim());
    if (!mounted) return;
    standing == null ? LavkooTouch.error() : LavkooTouch.success();
    setState(() {
      _isSending = false;
      _standing = standing ?? _standing;
      _refusal = refusal;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.watch<AuthController>().isLoggedIn();
    final standing = _standing;
    final mayAsk = isSignedIn && (standing?.mayAsk ?? false);

    return LavkooPage(
      title: getTranslated('prices_for_businesses', context)!,
      onRefresh: isSignedIn ? _read : null,
      bottom: mayAsk
          ? LavkooActionBar(
              child: CustomButton(
                  isLoading: _isSending,
                  buttonText:
                      getTranslated('ask_for_wholesale_prices', context),
                  onTap: _ask))
          : null,
      slivers: [
        SliverToBoxAdapter(
          child: switch (standing) {
            _ when !isSignedIn => NotLoggedInWidget(
                fromPage: RouterHelper.wholesaleScreen,
                message: getTranslated(
                    'a_pharmacy_a_salon_or_a_small_shop_buys_here_at_prices_of_its_own',
                    context)),
            null when _isRead => LavkooAskAgain(onAsk: _read),
            null => const _Bones(),
            _ => _page(context, standing),
          },
        ),
      ],
    );
  }

  Widget _page(BuildContext context, WholesaleStanding standing) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _HowItStands(standing: standing),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: standing.mayAsk ? _fields(context) : _business(standing),
        ),
      ]);

  Widget _business(WholesaleStanding standing) => standing.businessName.isEmpty
      ? const SizedBox.shrink()
      : LavkooPanel(
          title: getTranslated('your_business', context)!,
          child: Column(children: [
            _fact('name_of_the_business', standing.businessName),
            if (standing.businessNumber.isNotEmpty)
              _fact('register_or_tax_number', standing.businessNumber),
          ]),
        );

  Widget _fact(String name, String value) {
    final palette = LavkooLook.of(context).palette;

    return LavkooFact(getTranslated(name, context)!, value,
        child: Text(value,
            textDirection: directionOf(value),
            textAlign: TextAlign.end,
            style: textBold.copyWith(fontSize: 15, color: palette.text)));
  }

  Widget _fields(BuildContext context) => Form(
        key: _form,
        child: LavkooFieldGroup(
          getTranslated('tell_us_about_your_business', context)!,
          children: [
            CustomTextFieldWidget(
              controller: _name,
              required: true,
              icon: Icons.storefront_outlined,
              capitalization: TextCapitalization.words,
              labelText: getTranslated('name_of_the_business', context),
              inputFormatters: [LengthLimitingTextInputFormatter(_longestName)],
              validator: (value) => ValidateCheck.validateEmptyText(
                  value, 'this_field_is_needed'),
            ),
            CustomTextFieldWidget(
              controller: _number,
              required: true,
              icon: Icons.receipt_long_outlined,
              labelText: getTranslated('register_or_tax_number', context),
              inputFormatters: [
                LengthLimitingTextInputFormatter(_longestNumber)
              ],
              validator: (value) => ValidateCheck.validateEmptyText(
                  value, 'this_field_is_needed'),
            ),
            CustomTextFieldWidget(
              controller: _note,
              maxLines: 3,
              inputType: TextInputType.multiline,
              inputAction: TextInputAction.newline,
              capitalization: TextCapitalization.sentences,
              labelText: getTranslated('what_do_you_buy_and_how_much', context),
              inputFormatters: [LengthLimitingTextInputFormatter(_longestNote)],
            ),
            if (_refusal case final refusal? when refusal.isNotEmpty)
              Semantics(
                liveRegion: true,
                child: Text(refusal,
                    style: textMedium.copyWith(
                        fontSize: 15,
                        height: 1.5,
                        color: LavkooLook.of(context).palette.error)),
              ),
          ],
        ),
      );
}

/// The one thing a business comes here for: whether it buys at prices of its own.
class _HowItStands extends StatelessWidget {
  const _HowItStands({required this.standing});

  final WholesaleStanding standing;

  @override
  Widget build(BuildContext context) {
    String said(String key) => getTranslated(key, context)!;
    final smallest = standing.smallestOrder;
    final (scene, title, note) = switch (standing.stage) {
      WholesaleStage.notAsked => (
          LavkooScene.shelf,
          said('ask_for_wholesale_prices'),
          said(
              'a_pharmacy_a_salon_or_a_small_shop_buys_here_at_prices_of_its_own')
        ),
      WholesaleStage.waiting => (
          LavkooScene.hourglass,
          said('your_request_is_with_us'),
          said('we_look_at_your_business_and_answer_here')
        ),
      WholesaleStage.refused => (
          LavkooScene.chat,
          said('we_could_not_say_yes_this_time'),
          standing.answer.isEmpty
              ? said('you_can_ask_again_with_other_details')
              : standing.answer
        ),
      WholesaleStage.member => (
          LavkooScene.parcelOpen,
          said('you_buy_at_wholesale_prices'),
          [
            said('you_see_your_price_at_every_product_that_has_one'),
            if (smallest != null)
              '${said('smallest_order')}: ${keptApart(PriceConverter.convertPrice(context, smallest))}',
          ].join('\n')
        ),
    };

    return LavkooEmpty(scene: scene, title: title, note: note, size: 148);
  }
}

class _Bones extends StatelessWidget {
  const _Bones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(spacing: 14, children: [
            LavkooBone(width: 148, height: 148, outline: RoundOutline.all(74)),
            const LavkooBone(width: 220, height: 24),
            for (var field = 0; field < 3; field++)
              LavkooBone(height: 58, outline: RoundOutline.all(16)),
          ]),
        ),
      );
}
