import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/features/pay_plans/controllers/plans_asking.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/features/pay_plans/domain/repositories/pay_plans_repository.dart';
import 'package:syriapharmacy/features/pay_plans/pay_later_preference.dart';
import 'package:syriapharmacy/features/pay_plans/widgets/pay_later_mark.dart';
import 'package:syriapharmacy/features/pay_plans/widgets/plans_sheet.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Under the price of a product: what it may be paid in later, for the chosen kind and number.
class LaterForAProduct extends StatelessWidget {
  const LaterForAProduct({super.key, required this.choice});

  final ProductChoice choice;

  @override
  Widget build(BuildContext context) {
    final shows = context.select<SplashController, bool>(
        (shop) => shop.configModel?.showsPlansOfAProduct ?? false);
    final product = choice.product.id;
    if (!shows || product == null) return const SizedBox.shrink();

    return LaterUnderAPrice(
      asked: !choice.isOffered
          ? null
          : PlansAsked.product(
              product: product,
              variant: choice.kindOfTheShop,
              file: choice.fileKey,
              quantity: choice.quantity,
              currency: PriceConverter.analyticsCurrencyCode(context),
              seen: _seen(context, writtenTotalOf(context, choice))),
    );
  }
}

/// Under the sums of the basket.
class LaterForTheBasket extends StatelessWidget {
  const LaterForTheBasket(
      {super.key, required this.bill, this.coupon, this.margin});

  final CartBill bill;
  final String? coupon;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final shows = context.select<SplashController, bool>(
        (shop) => shop.configModel?.showsPlansOfTheBasket ?? false);
    if (!shows) return const SizedBox.shrink();

    return LaterUnderAPrice(
      margin: margin,
      asked: bill.chosen.isEmpty
          ? null
          : PlansAsked.basket(
              coupon: coupon,
              currency: PriceConverter.analyticsCurrencyCode(context),
              seen: _seen(
                  context,
                  [
                    for (final line in bill.chosen)
                      '${line.id}:${line.quantity}',
                    PriceConverter.convertPrice(context, bill.total),
                  ].join(' '))),
    );
  }
}

/// Two markets may trade in one currency and still have other companies, so the market is part of the question.
String _seen(BuildContext context, String what) => [
      if (StorefrontConfig.enabled)
        context.read<StorefrontController>().current.code,
      Localizations.localeOf(context),
      what,
    ].join(' ');

/// The plans of what is [asked] about. It stands nowhere near the price until the shop has said that there are any, and closes where there
/// are none: no figure of it is the app's own.
class LaterUnderAPrice extends StatefulWidget {
  const LaterUnderAPrice({super.key, required this.asked, this.margin});

  /// Null while nothing is chosen that could be bought.
  final PlansAsked? asked;
  final EdgeInsetsGeometry? margin;

  @override
  State<LaterUnderAPrice> createState() => _LaterUnderAPriceState();
}

class _LaterUnderAPriceState extends State<LaterUnderAPrice> {
  late final PlansAsking _asking = PlansAsking(
    repository: di.sl<PayPlansRepositoryInterface>(),
    guest: () =>
        mounted ? context.read<AuthController>().getGuestToken() : null,
  );

  /// The one whose plan is open; it stays open when another kind or number is chosen.
  String? _shown;

  @override
  void initState() {
    super.initState();
    _asking.ask(widget.asked);
  }

  @override
  void didUpdateWidget(LaterUnderAPrice old) {
    super.didUpdateWidget(old);
    _asking.ask(widget.asked);
  }

  @override
  void dispose() {
    _asking.dispose();
    super.dispose();
  }

  PayLaterCompany _openOf(List<PayLaterCompany> companies) {
    PayLaterCompany? named(String? key) =>
        companies.where((company) => company.key == key).firstOrNull;
    final open =
        named(_shown) ?? named(PayLaterPreference.gateway) ?? companies.first;
    _shown = open.key;
    return open;
  }

  void _choose(PayLaterCompany company) {
    LavkooTouch.selection();
    PayLaterPreference.gateway = company.key;
    setState(() => _shown = company.key);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _asking,
        builder: (context, _) => LavkooGrows(
          duration: LavkooMotion.of(context).duration,
          alignment: AlignmentDirectional.topStart,
          child: _plans(context),
        ),
      );

  Widget _plans(BuildContext context) {
    final companies = _asking.companies;
    if (companies.isEmpty && !_asking.isWaiting) {
      return const SizedBox(width: double.infinity);
    }

    return Padding(
      padding: widget.margin ?? const EdgeInsets.only(top: 14),
      child: LavkooPane(
        kind: PaneKind.inset,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: companies.isEmpty
            ? const _Bones()
            : _Plan(
                companies: companies,
                open: _openOf(companies),
                priceOfAll:
                    (widget.asked?.quantity ?? 1) > 1 ? _asking.amount : null,
                onChoose: _choose),
      ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan(
      {required this.companies,
      required this.open,
      required this.priceOfAll,
      required this.onChoose});

  final List<PayLaterCompany> companies;
  final PayLaterCompany open;

  /// What the plan is of as the shop wrote it, with its currency, where it is more than the price above it.
  final String? priceOfAll;
  final void Function(PayLaterCompany company) onChoose;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: look.palette.mutedText);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: getTranslated('pay_plan_pay_later', context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (companies.length == 1)
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: PayLaterMark(open))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final company in companies)
              _Choice(
                  company: company,
                  isOpen: company.key == open.key,
                  onTap: () => onChoose(company)),
          ]),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Text(open.line,
              style: textBold.copyWith(
                  fontSize: 15.5, height: 1.5, color: look.palette.text)),
        ),
        const SizedBox(height: 8),
        _Payments(plan: open),
        const SizedBox(height: 8),
        if (priceOfAll case final written? when written.isNotEmpty)
          Text('${getTranslated('pay_plan_for_all_of_it', context)}: $written',
              style: quiet),
        Text(open.feesLine, style: quiet),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            style: TextButton.styleFrom(
                minimumSize: const Size(44, 48),
                padding: EdgeInsets.zero,
                foregroundColor: look.palette.text),
            onPressed: () => unawaited(PlansSheet.show(context, companies)),
            child: Text(
                getTranslated(
                    companies.length == 1
                        ? 'pay_plan_how_it_works'
                        : 'pay_plan_compare_the_plans',
                    context)!,
                style: textBold.copyWith(
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                    color: look.palette.text)),
          ),
        ),
      ]),
    );
  }
}

/// A company to look at. A touch opens its plan and starts nothing.
class _Choice extends StatelessWidget {
  const _Choice(
      {required this.company, required this.isOpen, required this.onTap});

  final PayLaterCompany company;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final corners = look.shape.radiusButton.clamp(0, 16).toDouble();

    return LavkooPress(
      onTap: onTap,
      label: company.name,
      isSelected: isOpen,
      outline: RoundOutline.all(corners),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 52),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: isOpen ? look.garden.strongFill : null,
            borderRadius: BorderRadius.circular(corners),
            border: Border.all(
                width: isOpen ? 1.6 : 1,
                color: isOpen ? look.palette.text : look.garden.strongLine)),
        child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Flexible(child: PayLaterMark(company))]),
      ),
    );
  }
}

/// The payments beside each other, each as long as it is large: the one of today is full, the later ones are still open.
class _Payments extends StatelessWidget {
  const _Payments({required this.plan});

  final PayLaterCompany plan;

  static int _lengthOf(PlanRow payment) =>
      (payment.share * 1000).round().clamp(1, 1 << 30);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return ExcludeSemantics(
      child: Row(children: [
        for (final (index, payment) in [plan.first, ...plan.later].indexed)
          Expanded(
            flex: _lengthOf(payment),
            child: Container(
              height: 8,
              margin: EdgeInsetsDirectional.only(start: index == 0 ? 0 : 4),
              decoration: BoxDecoration(
                  color: index == 0 ? look.palette.text : null,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: look.palette.text, width: 1.4)),
            ),
          ),
      ]),
    );
  }
}

class _Bones extends StatelessWidget {
  const _Bones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooBone.line(26, share: .3),
          const SizedBox(height: 12),
          LavkooBone.line(18, share: .9),
          const SizedBox(height: 12),
          LavkooBone.line(8),
          const SizedBox(height: 12),
          LavkooBone.line(16, share: .5),
          const SizedBox(height: 40),
        ]),
      );
}
