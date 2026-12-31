import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/asked_question.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What was asked about a product with the shop's answers, and the way to ask. It is not there in a shop that takes no questions.
class AskedAboutIt extends StatefulWidget {
  const AskedAboutIt({super.key, required this.product});

  final int product;

  @override
  State<AskedAboutIt> createState() => _AskedAboutItState();
}

class _AskedAboutItState extends State<AskedAboutIt> {
  final List<AskedQuestion> _asked = [];
  int _page = 0;
  int _total = 0;
  String _beware = '';
  bool _isReading = false;

  @override
  void initState() {
    super.initState();
    if (context
            .read<SplashController>()
            .configModel
            ?.offers('product_questions') ==
        true) {
      _read();
    }
  }

  Future<void> _read() async {
    final answer = await context
        .read<ProductDetailsController>()
        .questionsAbout(widget.product, page: _page + 1);
    if (!mounted) return;
    setState(() {
      _isReading = false;
      if (answer == null) return;
      _page++;
      _asked.addAll(answer.asked);
      _total = answer.total;
      _beware = answer.beware;
    });
  }

  void _ask() {
    final isKnown = context.read<AuthController>().isLoggedIn();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => isKnown
          ? AskSheet(product: widget.product)
          : const NotLoggedInBottomSheetWidget(
              fromPage: RouterHelper.productDetailsScreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_page == 0) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.6, color: palette.mutedText);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('questions_and_answers', context)!,
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 6),
          trailing: _total == 0 ? null : LavkooTally(_total)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_asked.isEmpty)
            Text(getTranslated('nobody_asked_about_it_yet', context)!,
                style: quiet.copyWith(fontSize: 15)),
          for (final one in _asked) _Answered(one),
          if (_asked.length < _total)
            CustomButton(
                isBorder: true,
                isLoading: _isReading,
                buttonText: getTranslated('see_more', context),
                onTap: () {
                  setState(() => _isReading = true);
                  _read();
                }),
          const SizedBox(height: 14),
          CustomButton(
              isBorder: true,
              buttonText: getTranslated('ask_about_this_product', context),
              onTap: _ask),
          if (_beware.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_beware, style: quiet)),
        ]),
      ),
    ]);
  }
}

class _Answered extends StatelessWidget {
  const _Answered(this.one);

  final AskedQuestion one;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.border))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(one.question,
            textDirection: directionOf(one.question),
            style: textBold.copyWith(
                fontSize: 15.5, height: 1.5, color: palette.text)),
        const SizedBox(height: 6),
        Text(one.answer,
            textDirection: directionOf(one.answer),
            style: textRegular.copyWith(
                fontSize: 15.5, height: 1.7, color: palette.text)),
        if (one.answeredBy.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(one.answeredBy,
              style:
                  textMedium.copyWith(fontSize: 14, color: palette.mutedText)),
        ],
      ]),
    );
  }
}

/// Where a customer writes the question.
class AskSheet extends StatefulWidget {
  const AskSheet({super.key, required this.product});

  final int product;

  @override
  State<AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<AskSheet> {
  static const int _shortest = 3;
  static const int _longest = 500;

  final TextEditingController _words = TextEditingController();
  String? _refusal;
  bool _isSending = false;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final question = _words.text.trim();
    if (question.length < _shortest) {
      setState(() => _refusal = getTranslated('write_your_question', context));
      return;
    }
    setState(() {
      _refusal = null;
      _isSending = true;
    });
    final refusal = await context
        .read<ProductDetailsController>()
        .ask(widget.product, question);
    if (!mounted) return;
    if (refusal != null) {
      setState(() {
        _isSending = false;
        _refusal = refusal;
      });
      return;
    }
    showCustomSnackBarWidget(
        getTranslated('your_question_was_sent', context), context,
        snackBarType: SnackBarType.success);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('ask_about_this_product', context),
        note: getTranslated('the_answer_comes_to_your_inbox', context),
        action: Column(mainAxisSize: MainAxisSize.min, children: [
          OrderRefusal(_refusal),
          CustomButton(
              isLoading: _isSending,
              buttonText: getTranslated('send', context),
              onTap: _send),
        ]),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: CustomTextFieldWidget(
              maxLines: 4,
              inputFormatters: [LengthLimitingTextInputFormatter(_longest)],
              hintText: getTranslated('write_your_question', context),
              controller: _words,
              onChanged: (_) => setState(() => _refusal = null),
              inputType: TextInputType.multiline,
              inputAction: TextInputAction.newline),
        ),
      );
}
